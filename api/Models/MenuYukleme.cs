using System.ComponentModel.DataAnnotations;

namespace AuBot.Api.Models;

/// <summary>
/// Yönetici tarafından yüklenen (veya sistem başlangıcında içe aktarılan)
/// aylık Excel menü dosyasının kayıt ve uyarı geçmişini temsil eder (5. Hafta Görevi).
/// </summary>
public class MenuYukleme
{
    public int Id { get; set; }

    [Required(ErrorMessage = "Dosya adı zorunludur.")]
    [StringLength(260)]
    public string DosyaAdi { get; set; } = string.Empty;

    [Range(2020, 2100)]
    public int Yil { get; set; }

    [Range(1, 12)]
    public int Ay { get; set; }

    public OgunTuru Ogun { get; set; } = OgunTuru.Ogle;

    public string? YukleyenKullaniciId { get; set; }
    public Kullanici? YukleyenKullanici { get; set; }

    public DateTime YuklemeTarihi { get; set; } = DateTime.UtcNow;

    public int EklenenMenuSayisi { get; set; }
    public int GuncellenenMenuSayisi { get; set; }
    public int TatilGunuSayisi { get; set; }
    public int YeniYemekSayisi { get; set; }

    /// <summary>
    /// Ayrıştırma sırasında tespit edilen hatalı tarih, eksik sütun veya kalori toplamı uyarıları (satır sonu ile ayrılmış).
    /// </summary>
    public string? Uyarilar { get; set; }

    public ICollection<Menu> Menuler { get; set; } = new List<Menu>();
}
