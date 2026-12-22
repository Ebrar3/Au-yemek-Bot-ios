using Telegram.Bot;
using Telegram.Bot.Exceptions;
using Telegram.Bot.Polling;
using Telegram.Bot.Types;
using Telegram.Bot.Types.Enums;

namespace AuBot.Api.Services;

/// <summary>
/// Telegram Bot API (Telegram.Bot) uzun yoklama (long-polling) arka plan servisi (8. Hafta Görevi).
/// Token bilgisi güvenli biçimde User Secrets veya ortam değişkeni ("TelegramBot:Token") üzerinden okunur.
/// Token tanımlı değilse Web API'yi etkilemeden pasif modda bekler.
/// </summary>
public class TelegramBotBackgroundService : BackgroundService
{
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly IConfiguration _config;
    private readonly TelegramBotDurumServisi _durum;
    private readonly ILogger<TelegramBotBackgroundService> _logger;

    public TelegramBotBackgroundService(
        IServiceScopeFactory scopeFactory,
        IConfiguration config,
        TelegramBotDurumServisi durum,
        ILogger<TelegramBotBackgroundService> logger)
    {
        _scopeFactory = scopeFactory;
        _config = config;
        _durum = durum;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var aktif = _config.GetValue("TelegramBot:Aktif", true);
        var token = _config["TelegramBot:Token"]?.Trim();

        if (!aktif || string.IsNullOrWhiteSpace(token))
        {
            _durum.TokenEksikIsaretle();
            _logger.LogInformation(
                "TelegramBot:Token tanımlı değil; Telegram arka plan servisi pasif. " +
                "Etkinleştirmek için api klasöründe şu komutu çalıştırın: dotnet user-secrets set \"TelegramBot:Token\" \"<BOT_TOKEN>\"");
            return;
        }

        try
        {
            var botIstemcisi = new TelegramBotClient(token);
            var botBilgi = await botIstemcisi.GetMe(stoppingToken);
            _durum.BaslatildiIsaretle(botBilgi.Username);
            _logger.LogInformation("Telegram Bot başlatıldı: @{KullaniciAdi} (Id={Id})", botBilgi.Username, botBilgi.Id);

            var aliciAyarlari = new ReceiverOptions
            {
                AllowedUpdates = [UpdateType.Message, UpdateType.CallbackQuery]
            };

            await botIstemcisi.ReceiveAsync(
                GuncellemeIsleAsync,
                HataIsleAsync,
                aliciAyarlari,
                stoppingToken);
        }
        catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
        {
            _durum.DurdurulduIsaretle();
        }
        catch (Exception ex)
        {
            _durum.HataKaydet(ex.Message, durduruldu: true);
            _logger.LogError(ex, "Telegram Bot başlatılırken hata oluştu.");
        }
    }

    private async Task GuncellemeIsleAsync(ITelegramBotClient bot, Update update, CancellationToken ct)
    {
        try
        {
            using var scope = _scopeFactory.CreateScope();
            var telegramServisi = scope.ServiceProvider.GetRequiredService<TelegramBotServisi>();

            if (update.CallbackQuery is { } callback && callback.Message is not null)
            {
                var chatId = callback.Message.Chat.Id;
                var kullaniciAdi = callback.From.Username ?? callback.From.FirstName;
                var paket = await telegramServisi.CallbackIsleAsync(chatId, kullaniciAdi, callback.Data ?? "adim:bugun_ogle", ct);

                await bot.AnswerCallbackQuery(callback.Id, text: paket.ToastMesaji, cancellationToken: ct);

                try
                {
                    await bot.EditMessageText(
                        chatId: chatId,
                        messageId: callback.Message.MessageId,
                        text: paket.MesajMetni,
                        replyMarkup: paket.InlineKlavye,
                        cancellationToken: ct);
                }
                catch (ApiRequestException ex) when (ex.Message.Contains("message is not modified", StringComparison.OrdinalIgnoreCase))
                {
                    // Aynı butona art arda basıldığında Telegram'ın döndürdüğü zararsız uyarıyı yoksay
                }
                return;
            }

            if (update.Message is { Text: { } metin } mesaj)
            {
                var chatId = mesaj.Chat.Id;
                var kullaniciAdi = mesaj.From?.Username ?? mesaj.From?.FirstName;
                var paket = await telegramServisi.GirdiIsleAsync(chatId, kullaniciAdi, metin, ct);

                await bot.SendMessage(
                    chatId: chatId,
                    text: paket.MesajMetni,
                    replyMarkup: paket.InlineKlavye,
                    cancellationToken: ct);
            }
        }
        catch (Exception ex)
        {
            _durum.HataKaydet(ex.Message);
            _logger.LogError(ex, "Telegram güncellemesi işlenirken hata oluştu (UpdateId={UpdateId}).", update.Id);
        }
    }

    private Task HataIsleAsync(ITelegramBotClient bot, Exception ex, CancellationToken ct)
    {
        var mesaj = ex is ApiRequestException apiEx
            ? $"Telegram API Hatası [{apiEx.ErrorCode}]: {apiEx.Message}"
            : ex.Message;

        _durum.HataKaydet(mesaj);
        _logger.LogWarning(ex, "Telegram yoklama hatası: {Mesaj}", mesaj);
        return Task.CompletedTask;
    }
}
