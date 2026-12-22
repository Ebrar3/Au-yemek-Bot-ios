using System.ComponentModel.DataAnnotations;

namespace AuBot.Api.Dtos;

/// <summary>
/// Tek bir yemek puanlama ve yorum kaydının API yanıt modeli (6. Hafta Görevi).
/// </summary>
public record DegerlendirmeDto(
    int Id,
    string? KullaniciId,
    string KullaniciAdi,
    int MenuId,
    int YemekId,
    string YemekAdi,
    int Puan,
    string? Yorum,
    DateTime Tarih,
    bool Onaylandi
);

/// <summary>
/// Öğrencinin bir menüdeki yemeğe 1–5 arası puan ve isteğe bağlı yorum ekleme isteği (POST /api/degerlendirmeler).
/// </summary>
public class DegerlendirmeOlusturDto
{
    [Range(1, int.MaxValue, ErrorMessage = "Geçerli bir menü seçilmelidir.")]
    public int MenuId { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Geçerli bir yemek seçilmelidir.")]
    public int YemekId { get; set; }

    [Range(1, 5, ErrorMessage = "Puan 1 ile 5 arasında olmalıdır.")]
    public int Puan { get; set; }

    [StringLength(500, ErrorMessage = "Yorum en fazla 500 karakter olabilir.")]
    public string? Yorum { get; set; }
}

/// <summary>
/// Yönetici yorum moderasyonunda onay durumunu güncelleme isteği (PUT /api/degerlendirmeler/{id}/onay).
/// </summary>
public class DegerlendirmeOnayDto
{
    public bool Onaylandi { get; set; }
}

/// <summary>
/// En beğenilen / en az beğenilen yemekler istatistik satırı.
/// </summary>
public record YemekPuanIstatistikDto(
    int YemekId,
    string YemekAdi,
    int KategoriId,
    string KategoriAdi,
    int? Kalori,
    double OrtalamaPuan,
    int DegerlendirmeSayisi
);

/// <summary>
/// GET /api/degerlendirmeler/istatistikler yanıt modeli.
/// </summary>
public record PopulerYemeklerDto(
    IReadOnlyList<YemekPuanIstatistikDto> EnBegenilenler,
    IReadOnlyList<YemekPuanIstatistikDto> EnAzBegenilenler
);

/// <summary>1–5 yıldız puan dağılımı (PieChart / BarChart için – 8. Hafta).</summary>
public record PuanDagilimDto(
    int Puan,
    int Adet
);

/// <summary>Kategori bazlı ortalama memnuniyet puanı (BarChart için – 8. Hafta).</summary>
public record KategoriPuanIstatistikDto(
    int KategoriId,
    string KategoriAdi,
    double OrtalamaPuan,
    int DegerlendirmeSayisi
);

/// <summary>Günlük ortalama puan trendi (LineChart için – 8. Hafta).</summary>
public record GunlukPuanTrendDto(
    DateOnly Tarih,
    double OrtalamaPuan,
    int Adet
);

/// <summary>
/// Yönetici paneli memnuniyet ve puan grafikleri özeti (GET /api/degerlendirmeler/yonetim-ozeti – 8. Hafta).
/// </summary>
public record YonetimIstatistikOzetiDto(
    int ToplamDegerlendirme,
    int OnayliSayisi,
    int BekleyenSayisi,
    double GenelOrtalamaPuan,
    int DegerlendirilenYemekSayisi,
    IReadOnlyList<PuanDagilimDto> PuanDagilimi,
    IReadOnlyList<KategoriPuanIstatistikDto> KategoriOrtalamalari,
    IReadOnlyList<GunlukPuanTrendDto> GunlukTrend,
    IReadOnlyList<YemekPuanIstatistikDto> EnBegenilenler,
    IReadOnlyList<YemekPuanIstatistikDto> EnAzBegenilenler
);
