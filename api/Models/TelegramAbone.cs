using System.ComponentModel.DataAnnotations;

namespace AuBot.Api.Models;

/// <summary>
/// Telegram botu ile etkileşime geçen abonelerin sohbet durumu ve bildirim tercihleri (8. Hafta Görevi).
/// </summary>
public class TelegramAbone
{
    public int Id { get; set; }

    public long ChatId { get; set; }

    [StringLength(120)]
    public string? TelegramKullaniciAdi { get; set; }

    public string? KullaniciId { get; set; }
    public Kullanici? Kullanici { get; set; }

    public DateOnly? SeciliTarih { get; set; }

    public OgunTuru SeciliOgun { get; set; } = OgunTuru.Ogle;

    public TimeOnly? BildirimSaati { get; set; }

    public bool Aktif { get; set; } = true;

    public DateTime SonEtkilesimTarihi { get; set; } = DateTime.UtcNow;
}
