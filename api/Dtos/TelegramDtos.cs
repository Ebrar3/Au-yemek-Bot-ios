using System.ComponentModel.DataAnnotations;
using AuBot.Api.Models;

namespace AuBot.Api.Dtos;

/// <summary>
/// Telegram Bot çalışma durumu ve abone özeti (GET /api/telegram/durum).
/// </summary>
public record TelegramDurumDto(
    bool TokenTanimliMi,
    bool CalisiyorMu,
    string? BotKullaniciAdi,
    DateTime? BaslangicZamani,
    int ToplamAboneSayisi,
    int AktifAboneSayisi,
    string? SonHata,
    string KurulumNotu
);

/// <summary>
/// TelegramAboneleri tablosundaki abone kaydı DTO'su (GET /api/telegram/aboneler).
/// </summary>
public record TelegramAboneDto(
    int Id,
    long ChatId,
    string? TelegramKullaniciAdi,
    string? KullaniciId,
    DateOnly? SeciliTarih,
    OgunTuru SeciliOgun,
    string SeciliOgunAdi,
    TimeOnly? BildirimSaati,
    bool Aktif,
    DateTime SonEtkilesimTarihi
);

/// <summary>
/// Inline Keyboard butonunun JSON önizleme modeli (Swagger test-callback yanıtı için).
/// </summary>
public record TelegramInlineButonDto(
    string Etiket,
    string CallbackData
);

/// <summary>
/// Telegram komut veya Inline Keyboard callback test isteği (POST /api/telegram/test-callback).
/// </summary>
public class TelegramTestIstegiDto
{
    /// <summary>Simüle edilecek Telegram ChatId değeri (varsayılan: 100001).</summary>
    public long ChatId { get; set; } = 100001;

    /// <summary>İsteğe bağlı Telegram kullanıcı adı.</summary>
    [StringLength(120)]
    public string? KullaniciAdi { get; set; } = "demo_ogrenci";

    /// <summary>
    /// Komut ("/start", "/aksam", "/yardim") veya Inline Keyboard callback verisi
    /// ("adim:bugun_ogle", "adim:aksam:2026-12-14:1", "adim:ertesi_gun_ogle:2026-12-14:1", "adim:puanlama:2026-12-14:1").
    /// </summary>
    [Required(ErrorMessage = "Komut veya callback verisi zorunludur.")]
    [StringLength(128)]
    public string Girdi { get; set; } = "/start";
}

/// <summary>
/// Telegram mesajı ve Inline Keyboard buton matrisinin önizleme yanıtı.
/// </summary>
public record TelegramTestYanitDto(
    string Girdi,
    string MesajMetni,
    string? ToastMesaji,
    IReadOnlyList<IReadOnlyList<TelegramInlineButonDto>> InlineKlavye
);
