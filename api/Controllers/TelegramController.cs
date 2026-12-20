using AuBot.Api.Data;
using AuBot.Api.Dtos;
using AuBot.Api.Models;
using AuBot.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AuBot.Api.Controllers;

/// <summary>
/// Telegram Bot API durum kontrolü, abone yönetimi ve Inline Keyboard akış testi uç noktaları (8. Hafta Görevi).
/// </summary>
[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public class TelegramController : ControllerBase
{
    private readonly YemekBotDbContext _db;
    private readonly TelegramBotDurumServisi _durum;
    private readonly TelegramBotServisi _telegramServisi;

    public TelegramController(
        YemekBotDbContext db,
        TelegramBotDurumServisi durum,
        TelegramBotServisi telegramServisi)
    {
        _db = db;
        _durum = durum;
        _telegramServisi = telegramServisi;
    }

    // GET: api/telegram/durum
    /// <summary>
    /// Telegram Bot arka plan servisinin çalışma durumunu ve abone sayılarını döndürür.
    /// </summary>
    [HttpGet("durum")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(TelegramDurumDto), StatusCodes.Status200OK)]
    public async Task<ActionResult<TelegramDurumDto>> GetDurum(CancellationToken ct)
    {
        var toplamAbone = await _db.TelegramAboneleri.AsNoTracking().CountAsync(ct);
        var aktifAbone = await _db.TelegramAboneleri.AsNoTracking().CountAsync(t => t.Aktif, ct);

        var kurulumNotu = _durum.CalisiyorMu
            ? $"Telegram botu (@{_durum.BotKullaniciAdi}) aktif olarak çalışıyor."
            : "BotFather üzerinden alınan token'ı güvenli saklamak için api klasöründe 'dotnet user-secrets set \"TelegramBot:Token\" \"<TOKEN>\"' komutunu çalıştırın.";

        return Ok(new TelegramDurumDto(
            _durum.TokenTanimliMi,
            _durum.CalisiyorMu,
            _durum.BotKullaniciAdi,
            _durum.BaslangicZamani,
            toplamAbone,
            aktifAbone,
            _durum.SonHata,
            kurulumNotu
        ));
    }

    // GET: api/telegram/aboneler
    /// <summary>
    /// Telegram botu ile etkileşime geçmiş aboneleri listeler (Yalnızca Yönetici).
    /// </summary>
    [HttpGet("aboneler")]
    [Authorize(Roles = Roller.Yonetici)]
    [ProducesResponseType(typeof(IEnumerable<TelegramAboneDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IEnumerable<TelegramAboneDto>>> GetAboneler(CancellationToken ct)
    {
        var liste = await _db.TelegramAboneleri
            .AsNoTracking()
            .OrderByDescending(t => t.SonEtkilesimTarihi)
            .Select(t => new TelegramAboneDto(
                t.Id,
                t.ChatId,
                t.TelegramKullaniciAdi,
                t.KullaniciId,
                t.SeciliTarih,
                t.SeciliOgun,
                MenuIslemleri.OgunAdi(t.SeciliOgun),
                t.BildirimSaati,
                t.Aktif,
                t.SonEtkilesimTarihi
            ))
            .ToListAsync(ct);

        return Ok(liste);
    }

    // POST: api/telegram/test-callback
    /// <summary>
    /// Swagger üzerinden Telegram komutlarını (/start, /aksam, /yardim) veya Inline Keyboard callback verilerini
    /// ("adim:ertesi_gun_ogle:2026-12-14:1", "adim:puanlama:2026-12-14:1") simüle ederek oluşan mesaj ve butonları döndürür.
    /// </summary>
    [HttpPost("test-callback")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(TelegramTestYanitDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<TelegramTestYanitDto>> TestCallback(
        [FromBody] TelegramTestIstegiDto istek,
        CancellationToken ct)
    {
        var paket = await _telegramServisi.GirdiIsleAsync(
            istek.ChatId,
            istek.KullaniciAdi,
            istek.Girdi,
            ct);

        return Ok(new TelegramTestYanitDto(
            istek.Girdi,
            paket.MesajMetni,
            paket.ToastMesaji,
            paket.KlavyeSatirlari
        ));
    }
}
