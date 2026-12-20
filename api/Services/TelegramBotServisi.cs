using System.Globalization;
using System.Text;
using AuBot.Api.Data;
using AuBot.Api.Dtos;
using AuBot.Api.Models;
using Microsoft.EntityFrameworkCore;
using Telegram.Bot.Types.ReplyMarkups;

namespace AuBot.Api.Services;

/// <summary>
/// Telegram mesajı, InlineKeyboardMarkup ve API önizleme verisini bir arada taşıyan yanıt paketi.
/// </summary>
public record TelegramYanitPaketi(
    string MesajMetni,
    InlineKeyboardMarkup InlineKlavye,
    IReadOnlyList<IReadOnlyList<TelegramInlineButonDto>> KlavyeSatirlari,
    string? ToastMesaji = null
);

/// <summary>
/// Telegram Bot API komutlarını (/start, /menu, /aksam, /yardim) ve Inline Keyboard
/// callback etkileşimlerini (Öğle/Akşam/Vejetaryen, Ertesi/Önceki Gün, Puanlama, Yardım)
/// ortak BotServisi üzerinden işleyen servis (8. Hafta Görevi).
/// </summary>
public class TelegramBotServisi
{
    private readonly BotServisi _botServisi;
    private readonly YemekBotDbContext _db;

    public TelegramBotServisi(BotServisi botServisi, YemekBotDbContext db)
    {
        _botServisi = botServisi;
        _db = db;
    }

    /// <summary>
    /// Kullanıcıdan gelen metin komutunu veya callback verisini tek noktadan işler.
    /// </summary>
    public async Task<TelegramYanitPaketi> GirdiIsleAsync(
        long chatId,
        string? kullaniciAdi,
        string? girdi,
        CancellationToken ct = default)
    {
        var temiz = (girdi ?? "/start").Trim();

        if (temiz.StartsWith("adim:", StringComparison.OrdinalIgnoreCase) ||
            temiz.StartsWith("yemek:", StringComparison.OrdinalIgnoreCase) ||
            temiz.StartsWith("puan:", StringComparison.OrdinalIgnoreCase))
        {
            return await CallbackIsleAsync(chatId, kullaniciAdi, temiz, ct);
        }

        var secenek = KomutuSecenegeCevir(temiz);
        var adim = await _botServisi.AdimGetirAsync(secenek, tarih: null, ogun: null, ct);
        await AboneyiGuncelleAsync(chatId, kullaniciAdi, adim.Tarih, adim.Ogun, ct);

        return AdimdanPaketOlustur(adim);
    }

    /// <summary>
    /// Inline Keyboard butonuna tıklandığında gelen callback_data metnini ayrıştırıp işler.
    /// Biçimler:
    ///   - adim:{secenek}:{yyyy-MM-dd}:{(int)ogun}
    ///   - yemek:{menuId}:{yemekId}
    ///   - puan:{menuId}:{yemekId}:{1..5}
    /// </summary>
    public async Task<TelegramYanitPaketi> CallbackIsleAsync(
        long chatId,
        string? kullaniciAdi,
        string callbackData,
        CancellationToken ct = default)
    {
        var parcalar = callbackData.Split(':', StringSplitOptions.TrimEntries);
        if (parcalar.Length == 0)
            return await GirdiIsleAsync(chatId, kullaniciAdi, "/start", ct);

        switch (parcalar[0].ToLowerInvariant())
        {
            case "adim":
            {
                var secenek = parcalar.Length > 1 ? parcalar[1] : "bugun_ogle";
                DateOnly? tarih = parcalar.Length > 2 && DateOnly.TryParseExact(parcalar[2], "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var t)
                    ? t
                    : null;
                OgunTuru? ogun = parcalar.Length > 3 && int.TryParse(parcalar[3], out var o) && Enum.IsDefined(typeof(OgunTuru), o)
                    ? (OgunTuru)o
                    : null;

                var adim = await _botServisi.AdimGetirAsync(secenek, tarih, ogun, ct);
                await AboneyiGuncelleAsync(chatId, kullaniciAdi, adim.Tarih, adim.Ogun, ct);
                return AdimdanPaketOlustur(adim);
            }

            case "yemek":
            {
                if (parcalar.Length >= 3 &&
                    int.TryParse(parcalar[1], out var menuId) &&
                    int.TryParse(parcalar[2], out var yemekId))
                {
                    return await YemekPuanSeciciOlusturAsync(chatId, kullaniciAdi, menuId, yemekId, ct);
                }
                break;
            }

            case "puan":
            {
                if (parcalar.Length >= 4 &&
                    int.TryParse(parcalar[1], out var menuId) &&
                    int.TryParse(parcalar[2], out var yemekId) &&
                    int.TryParse(parcalar[3], out var puan))
                {
                    return await TelegramPuanKaydetAsync(chatId, kullaniciAdi, menuId, yemekId, puan, ct);
                }
                break;
            }
        }

        var varsayilan = await _botServisi.AdimGetirAsync("bugun_ogle", null, null, ct);
        await AboneyiGuncelleAsync(chatId, kullaniciAdi, varsayilan.Tarih, varsayilan.Ogun, ct);
        return AdimdanPaketOlustur(varsayilan);
    }

    // ------------------------------------------------------------------ Puanlama Akışı

    private async Task<TelegramYanitPaketi> YemekPuanSeciciOlusturAsync(
        long chatId,
        string? kullaniciAdi,
        int menuId,
        int yemekId,
        CancellationToken ct)
    {
        var menu = await _db.Menuler.AsNoTracking().FirstOrDefaultAsync(m => m.Id == menuId, ct);
        var yemek = await _db.Yemekler.AsNoTracking()
            .Include(y => y.Degerlendirmeler)
            .FirstOrDefaultAsync(y => y.Id == yemekId, ct);

        if (menu is null || yemek is null)
        {
            var geriAdim = await _botServisi.AdimGetirAsync("bugun_ogle", null, null, ct);
            return AdimdanPaketOlustur(geriAdim, "Seçilen yemek veya menü bulunamadı.");
        }

        await AboneyiGuncelleAsync(chatId, kullaniciAdi, menu.Tarih, menu.Ogun, ct);

        var onaylilar = yemek.Degerlendirmeler.Where(d => d.Onaylandi).ToList();
        var ortalamaMetni = onaylilar.Count > 0
            ? $"Mevcut ortalama: ⭐ {onaylilar.Average(d => d.Puan):0.0} ({onaylilar.Count} oy)"
            : "Bu yemek için henüz puan verilmemiş.";

        var mesaj =
            $"🍽️ {yemek.Ad}\n" +
            $"{ortalamaMetni}\n\n" +
            "Lütfen aşağıdaki butonlardan 1 ile 5 arasında puanınızı seçin:";

        var satirlar = new List<List<TelegramInlineButonDto>>
        {
            Enumerable.Range(1, 5)
                .Select(p => new TelegramInlineButonDto($"{p} ⭐", $"puan:{menuId}:{yemekId}:{p}"))
                .ToList(),
            new()
            {
                new TelegramInlineButonDto("↩️ Yemek Listesine Dön", $"adim:puanlama:{menu.Tarih:yyyy-MM-dd}:{(int)menu.Ogun}"),
                new TelegramInlineButonDto("📋 Menüye Dön", $"adim:{OgunKodu(menu.Ogun)}:{menu.Tarih:yyyy-MM-dd}:{(int)menu.Ogun}")
            }
        };

        return PaketOlustur(mesaj, satirlar);
    }

    private async Task<TelegramYanitPaketi> TelegramPuanKaydetAsync(
        long chatId,
        string? kullaniciAdi,
        int menuId,
        int yemekId,
        int puan,
        CancellationToken ct)
    {
        var gecerliPuan = Math.Clamp(puan, 1, 5);
        var menu = await _db.Menuler.AsNoTracking().FirstOrDefaultAsync(m => m.Id == menuId, ct);
        var yemek = await _db.Yemekler.AsNoTracking().FirstOrDefaultAsync(y => y.Id == yemekId, ct);

        if (menu is null || yemek is null)
        {
            var geriAdim = await _botServisi.AdimGetirAsync("bugun_ogle", null, null, ct);
            return AdimdanPaketOlustur(geriAdim, "Menü veya yemek bulunamadı.");
        }

        var abone = await AboneyiGuncelleAsync(chatId, kullaniciAdi, menu.Tarih, menu.Ogun, ct);

        var yeniDegerlendirme = new Degerlendirme
        {
            KullaniciId = abone.KullaniciId,
            MenuId = menuId,
            YemekId = yemekId,
            Puan = gecerliPuan,
            Yorum = null,
            Tarih = DateTime.UtcNow,
            Onaylandi = true
        };

        _db.Degerlendirmeler.Add(yeniDegerlendirme);
        await _db.SaveChangesAsync(ct);

        var yeniOrtalama = await _db.Degerlendirmeler
            .AsNoTracking()
            .Where(d => d.YemekId == yemekId && d.Onaylandi)
            .AverageAsync(d => (double)d.Puan, ct);

        var adim = await _botServisi.AdimGetirAsync(OgunKodu(menu.Ogun), menu.Tarih, menu.Ogun, ct);
        var onayMesaji =
            $"✅ {yemek.Ad} için {gecerliPuan}/5 ⭐ puanınız kaydedildi! (Yeni ortalama: ⭐ {yeniOrtalama:0.0})\n\n" +
            $"{adim.Baslik}\n\n{adim.Mesaj}";

        var satirlar = KlavyeSatirlariOlustur(adim);
        return PaketOlustur(onayMesaji, satirlar, $"⭐ {gecerliPuan}/5 puanınız kaydedildi!");
    }

    // ------------------------------------------------------------------ Yardımcılar

    private async Task<TelegramAbone> AboneyiGuncelleAsync(
        long chatId,
        string? kullaniciAdi,
        DateOnly seciliTarih,
        OgunTuru seciliOgun,
        CancellationToken ct)
    {
        var abone = await _db.TelegramAboneleri.FirstOrDefaultAsync(t => t.ChatId == chatId, ct);
        if (abone is null)
        {
            abone = new TelegramAbone
            {
                ChatId = chatId,
                TelegramKullaniciAdi = kullaniciAdi,
                SeciliTarih = seciliTarih,
                SeciliOgun = seciliOgun,
                Aktif = true,
                SonEtkilesimTarihi = DateTime.UtcNow
            };
            _db.TelegramAboneleri.Add(abone);
        }
        else
        {
            if (!string.IsNullOrWhiteSpace(kullaniciAdi))
                abone.TelegramKullaniciAdi = kullaniciAdi;
            abone.SeciliTarih = seciliTarih;
            abone.SeciliOgun = seciliOgun;
            abone.Aktif = true;
            abone.SonEtkilesimTarihi = DateTime.UtcNow;
        }

        await _db.SaveChangesAsync(ct);
        return abone;
    }

    private static TelegramYanitPaketi AdimdanPaketOlustur(BotAdimYanitDto adim, string? toast = null)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"🍽️ {adim.Baslik}");
        sb.AppendLine();
        sb.Append(adim.Mesaj);

        var satirlar = KlavyeSatirlariOlustur(adim);
        return PaketOlustur(sb.ToString(), satirlar, toast);
    }

    private static List<List<TelegramInlineButonDto>> KlavyeSatirlariOlustur(BotAdimYanitDto adim)
    {
        var satirlar = new List<List<TelegramInlineButonDto>>();

        // Puanlama modundaysak her yemek için tıklanabilir puanlama butonu ekle
        if (adim.PuanlamaModuMu && adim.MenuId.HasValue && adim.Yemekler.Count > 0)
        {
            foreach (var yemek in adim.Yemekler)
            {
                satirlar.Add(new List<TelegramInlineButonDto>
                {
                    new($"⭐ {yemek.Ad}", $"yemek:{adim.MenuId.Value}:{yemek.Id}")
                });
            }
        }

        // Seçenek butonlarını 2'şerli satırlar halinde Inline Keyboard olarak diz
        var geciciSatir = new List<TelegramInlineButonDto>();
        foreach (var buton in adim.SecenekButonlari)
        {
            var hedefTarih = buton.HedefTarih ?? adim.Tarih;
            var hedefOgun = buton.HedefOgun ?? adim.Ogun;
            var callback = $"adim:{buton.Kod}:{hedefTarih:yyyy-MM-dd}:{(int)hedefOgun}";

            geciciSatir.Add(new TelegramInlineButonDto(buton.Etiket, callback));
            if (geciciSatir.Count == 2)
            {
                satirlar.Add(geciciSatir);
                geciciSatir = new List<TelegramInlineButonDto>();
            }
        }

        if (geciciSatir.Count > 0)
            satirlar.Add(geciciSatir);

        return satirlar;
    }

    private static TelegramYanitPaketi PaketOlustur(
        string mesajMetni,
        List<List<TelegramInlineButonDto>> satirlar,
        string? toast = null)
    {
        var markupSatirlari = satirlar
            .Select(s => s.Select(b => InlineKeyboardButton.WithCallbackData(b.Etiket, b.CallbackData)).ToArray())
            .ToArray();

        return new TelegramYanitPaketi(
            mesajMetni,
            new InlineKeyboardMarkup(markupSatirlari),
            satirlar,
            toast);
    }

    private static string KomutuSecenegeCevir(string metin)
    {
        var ilkKelime = metin.Split(' ', StringSplitOptions.RemoveEmptyEntries)
            .FirstOrDefault()?
            .ToLowerInvariant() ?? "/start";

        // "/start@AuYemekBot" biçimindeki grup komutlarını temizle
        var atIndeks = ilkKelime.IndexOf('@');
        if (atIndeks > 0)
            ilkKelime = ilkKelime[..atIndeks];

        return ilkKelime switch
        {
            "/start" or "/menu" or "/bugun" or "/ogle" => "bugun_ogle",
            "/aksam" => "aksam",
            "/vejetaryen" => "vejetaryen",
            "/yarin" or "/ertesi" => "ertesi_gun_ogle",
            "/puanla" or "/puanlama" => "puanlama",
            "/yardim" or "/help" => "yardim",
            _ => "bugun_ogle"
        };
    }

    private static string OgunKodu(OgunTuru ogun) => ogun switch
    {
        OgunTuru.Aksam => "aksam",
        OgunTuru.Vejetaryen => "vejetaryen",
        _ => "ogle"
    };
}
