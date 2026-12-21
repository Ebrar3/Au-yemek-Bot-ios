using AuBot.Api.Models;

namespace AuBot.Api.Dtos;

/// <summary>
/// Etkileşimli sohbet botunda kullanıcıya sunulan tıklanabilir seçenek butonu (7. Hafta Görevi).
/// Hem Flutter sohbet botu ekranı hem de 8. haftadaki Telegram Inline Keyboard tarafından kullanılır.
/// </summary>
public record BotSecenekButonuDto(
    string Kod,
    string Etiket,
    DateOnly? HedefTarih = null,
    OgunTuru? HedefOgun = null
);

/// <summary>
/// GET /api/bot/adim uç noktasının döndürdüğü zenginleştirilmiş etkileşimli bot adımı yanıtı.
/// </summary>
public record BotAdimYanitDto(
    string Secenek,
    string Baslik,
    string Mesaj,
    DateOnly Tarih,
    DateOnly BaslangicTarihi,
    OgunTuru Ogun,
    string OgunAdi,
    int? MenuId,
    int? ToplamKalori,
    bool TatilMi,
    string? Aciklama,
    bool PuanlamaModuMu,
    string? DestekEposta,
    IReadOnlyList<MenuYemekDto> Yemekler,
    IReadOnlyList<BotSecenekButonuDto> SecenekButonlari
);

/// <summary>
/// Desteklenen bot seçenek kodlarının açıklaması (Swagger / dokümantasyon için).
/// </summary>
public record BotSecenekBilgiDto(
    string Kod,
    string Etiket,
    string Aciklama
);
