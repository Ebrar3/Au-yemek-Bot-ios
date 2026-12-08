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
