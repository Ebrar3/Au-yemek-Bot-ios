using System.Globalization;
using System.Text;
using AuBot.Api.Data;
using AuBot.Api.Dtos;
using AuBot.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace AuBot.Api.Services;

/// <summary>
/// Seçenek / buton tabanlı etkileşimli sohbet botu iş mantığı (7. Hafta Görevi).
/// Varsayılan olarak Bugünün Öğle Menüsü ile açılır; Akşam/Vejetaryen geçişi,
/// Ertesi/Önceki Gün Öğle geçişi, Puanlama ve Yardım (ekip iletişim e-postası) adımlarını yönetir.
/// Aynı servis 8. haftada Telegram Bot API (Inline Keyboard) tarafından da doğrudan kullanılır.
/// </summary>
public class BotServisi
{
    public const string DestekEpostaAdresi = "aubot.destek@ankara.edu.tr";

    private static readonly CultureInfo TrKultur = new("tr-TR");
    private readonly YemekBotDbContext _db;

    public BotServisi(YemekBotDbContext db)
    {
        _db = db;
    }

    public static IReadOnlyList<BotSecenekBilgiDto> DesteklenenSecenekler() =>
    [
        new("bugun_ogle", "☀️ Bugünün Öğle Yemeği", "Varsayılan açılış adımı; bugünün (veya en yakın aktif günün) öğle menüsünü gösterir."),
        new("ogle", "☀️ Öğle Yemeği", "Seçili günün öğle menüsüne geçiş yapar."),
        new("aksam", "🌙 Akşam Yemeği", "Seçili günün akşam menüsüne geçiş yapar."),
        new("vejetaryen", "🥗 Vejetaryen Menüsü", "Seçili günün vejetaryen menüsüne geçiş yapar."),
        new("ertesi_gun_ogle", "⏭️ Ertesi Günün Öğle Yemeği", "Seçili günden sonraki ilk yemekhane gününün öğle menüsüne ilerler."),
        new("onceki_gun_ogle", "⏮️ Önceki Günün Öğle Yemeği", "İleri tarihe geçildikten sonra önceki yemekhane gününün öğle menüsüne döner."),
        new("puanlama", "⭐ Puanlama", "Seçili öğündeki yemekleri 1–5 arası hızlı puanlama için listeler."),
        new("yardim", "🆘 Yardım", "Hata/öneri bildirimi için geliştirici ekibin iletişim e-posta adresini gösterir.")
    ];

    public async Task<BotAdimYanitDto> AdimGetirAsync(
        string? secenek = "bugun_ogle",
        DateOnly? tarih = null,
        OgunTuru? ogun = null,
        CancellationToken ct = default)
    {
        var kod = NormalizeSecenek(secenek);
        var (baslangicTarihi, gercekBugunMu) = await BaslangicTarihiniBulAsync(ct);
        var mevcutTarih = tarih ?? baslangicTarihi;
        var mevcutOgun = ogun ?? OgunTuru.Ogle;

        if (kod == "yardim")
        {
            return YardimYanitiOlustur(mevcutTarih, baslangicTarihi, mevcutOgun);
        }

        if (kod == "puanlama")
        {
            return await PuanlamaYanitiOlusturAsync(mevcutTarih, baslangicTarihi, mevcutOgun, ct);
        }

        DateOnly hedefTarih;
        OgunTuru hedefOgun;

        switch (kod)
        {
            case "bugun_ogle":
                hedefTarih = baslangicTarihi;
                hedefOgun = OgunTuru.Ogle;
                break;

            case "ogle":
                hedefTarih = mevcutTarih;
                hedefOgun = OgunTuru.Ogle;
                break;

            case "aksam":
                hedefTarih = mevcutTarih;
                hedefOgun = OgunTuru.Aksam;
                break;

            case "vejetaryen":
                hedefTarih = mevcutTarih;
                hedefOgun = OgunTuru.Vejetaryen;
                break;

            case "ertesi_gun_ogle":
                hedefTarih = await SonrakiMenuTarihiniBulAsync(mevcutTarih, ct) ?? mevcutTarih.AddDays(1);
                hedefOgun = OgunTuru.Ogle;
                break;

            case "onceki_gun_ogle":
                hedefTarih = await OncekiMenuTarihiniBulAsync(mevcutTarih, ct) ?? mevcutTarih.AddDays(-1);
                hedefOgun = OgunTuru.Ogle;
                break;

            default:
                kod = "bugun_ogle";
                hedefTarih = baslangicTarihi;
                hedefOgun = OgunTuru.Ogle;
                break;
        }

        return await MenuYanitiOlusturAsync(kod, hedefTarih, baslangicTarihi, hedefOgun, gercekBugunMu, ct);
    }

    // ------------------------------------------------------------------ Yanıt Oluşturucular

    private async Task<BotAdimYanitDto> MenuYanitiOlusturAsync(
        string kod,
        DateOnly hedefTarih,
        DateOnly baslangicTarihi,
        OgunTuru hedefOgun,
        bool gercekBugunMu,
        CancellationToken ct)
    {
        var menu = await MenuyuGetirAsync(hedefTarih, hedefOgun, ct);
        var yemekler = menu is null ? new List<MenuYemekDto>() : MenuYemekleriniCevir(menu);

        var ogunAdi = MenuIslemleri.OgunAdi(hedefOgun);
        var tarihMetni = TarihBicimlendir(hedefTarih);
        var bugunEtiketi = hedefTarih == baslangicTarihi && gercekBugunMu ? "Bugünün " : string.Empty;
        var baslik = $"{bugunEtiketi}{ogunAdi} Menüsü • {tarihMetni}";

        var sb = new StringBuilder();
        if (menu is null)
        {
            sb.AppendLine($"{tarihMetni} tarihli {ogunAdi} menüsü veritabanında bulunamadı.");
            sb.Append("Farklı bir öğün veya gün seçmek için aşağıdaki butonları kullanabilirsiniz.");
        }
        else if (menu.TatilMi)
        {
            sb.AppendLine($"🎉 Resmi Tatil – {tarihMetni}");
            sb.AppendLine(menu.Aciklama ?? "Yemekhane bu tarihte hizmet vermemektedir.");
            sb.Append("Ertesi günün menüsüne geçmek için aşağıdaki seçenekleri kullanabilirsiniz.");
        }
        else
        {
            if (kod == "bugun_ogle" && !gercekBugunMu)
            {
                sb.AppendLine($"ℹ️ Bugün ({TarihBicimlendir(DateOnly.FromDateTime(DateTime.Today))}) için kayıtlı menü bulunmadığından aktif dönemdeki referans menü gösteriliyor.");
                sb.AppendLine();
            }

            foreach (var y in yemekler)
            {
                var kalori = y.Kalori.HasValue ? $" ({y.Kalori} kcal)" : string.Empty;
                var puan = y.OrtalamaPuan.HasValue ? $" • ⭐ {y.OrtalamaPuan:0.0}" : string.Empty;
                sb.AppendLine($"• {y.Ad}{kalori}{puan}");
            }

            if (menu.ToplamKalori.HasValue)
            {
                sb.AppendLine();
                sb.Append($"🔥 Toplam Enerji: {menu.ToplamKalori} kcal");
            }
        }

        var sonrakiVarMi = await SonrakiMenuTarihiniBulAsync(hedefTarih, ct) is not null;
        var vejetaryenVarMi = await _db.Menuler.AsNoTracking().AnyAsync(m => m.Tarih == hedefTarih && m.Ogun == OgunTuru.Vejetaryen, ct);

        var butonlar = MenuButonlariniOlustur(
            hedefTarih,
            baslangicTarihi,
            hedefOgun,
            puanlanabilirMi: menu is not null && !menu.TatilMi && yemekler.Count > 0,
            vejetaryenVarMi: vejetaryenVarMi,
            sonrakiVarMi: sonrakiVarMi);

        return new BotAdimYanitDto(
            Secenek: kod,
            Baslik: baslik,
            Mesaj: sb.ToString().TrimEnd(),
            Tarih: hedefTarih,
            BaslangicTarihi: baslangicTarihi,
            Ogun: hedefOgun,
            OgunAdi: ogunAdi,
            MenuId: menu?.Id,
            ToplamKalori: menu?.ToplamKalori,
            TatilMi: menu?.TatilMi ?? false,
            Aciklama: menu?.Aciklama,
            PuanlamaModuMu: false,
            DestekEposta: null,
            Yemekler: yemekler,
            SecenekButonlari: butonlar
        );
    }

    private async Task<BotAdimYanitDto> PuanlamaYanitiOlusturAsync(
        DateOnly hedefTarih,
        DateOnly baslangicTarihi,
        OgunTuru hedefOgun,
        CancellationToken ct)
    {
        var menu = await MenuyuGetirAsync(hedefTarih, hedefOgun, ct);
        var yemekler = menu is null ? new List<MenuYemekDto>() : MenuYemekleriniCevir(menu);
        var ogunAdi = MenuIslemleri.OgunAdi(hedefOgun);
        var tarihMetni = TarihBicimlendir(hedefTarih);

        var sb = new StringBuilder();
        if (menu is null || menu.TatilMi || yemekler.Count == 0)
        {
            sb.Append($"{tarihMetni} ({ogunAdi}) için puanlanabilecek yemek bulunmamaktadır.");
        }
        else
        {
            sb.AppendLine($"⭐ {tarihMetni} – {ogunAdi} Menüsü Puanlama");
            sb.AppendLine("Aşağıdaki yemeklerden birini seçerek 1–5 arası puan verebilir ve yorum yazabilirsiniz:");
            sb.AppendLine();
            foreach (var y in yemekler)
            {
                var mevcutPuan = y.OrtalamaPuan.HasValue ? $" (Mevcut: ⭐ {y.OrtalamaPuan:0.0})" : " (Henüz puanlanmadı)";
                sb.AppendLine($"• {y.Ad}{mevcutPuan}");
            }
        }

        var sonrakiVarMi = await SonrakiMenuTarihiniBulAsync(hedefTarih, ct) is not null;
        var butonlar = new List<BotSecenekButonuDto>
        {
            new(OgunKodu(hedefOgun), $"📋 {ogunAdi} Menüsüne Dön", hedefTarih, hedefOgun)
        };

        if (hedefOgun != OgunTuru.Aksam)
            butonlar.Add(new("aksam", "🌙 Akşam Yemeği", hedefTarih, OgunTuru.Aksam));
        else
            butonlar.Add(new("ogle", "☀️ Öğle Yemeği", hedefTarih, OgunTuru.Ogle));

        if (sonrakiVarMi)
            butonlar.Add(new("ertesi_gun_ogle", "⏭️ Ertesi Günün Öğle Yemeği", hedefTarih, OgunTuru.Ogle));

        if (hedefTarih > baslangicTarihi)
            butonlar.Add(new("onceki_gun_ogle", "⏮️ Önceki Günün Öğle Yemeği", hedefTarih, OgunTuru.Ogle));

        butonlar.Add(new("yardim", "🆘 Yardım", hedefTarih, hedefOgun));

        return new BotAdimYanitDto(
            Secenek: "puanlama",
            Baslik: $"Hızlı Yemek Puanlama • {tarihMetni}",
            Mesaj: sb.ToString().TrimEnd(),
            Tarih: hedefTarih,
            BaslangicTarihi: baslangicTarihi,
            Ogun: hedefOgun,
            OgunAdi: ogunAdi,
            MenuId: menu?.Id,
            ToplamKalori: menu?.ToplamKalori,
            TatilMi: menu?.TatilMi ?? false,
            Aciklama: menu?.Aciklama,
            PuanlamaModuMu: true,
            DestekEposta: null,
            Yemekler: yemekler,
            SecenekButonlari: butonlar
        );
    }

    private static BotAdimYanitDto YardimYanitiOlustur(
        DateOnly hedefTarih,
        DateOnly baslangicTarihi,
        OgunTuru hedefOgun)
    {
        var mesaj =
            "🆘 Aü Bot Yardım ve Destek\n\n" +
            "Ankara Üniversitesi Yemekhane Asistanı (Aü Bot) ile metin yazmanıza gerek kalmadan " +
            "seçenek butonlarıyla günlük Öğle, Akşam ve Vejetaryen menülerini inceleyebilir, " +
            "ertesi/önceki günlere geçebilir ve yemeklere 1–5 arası puan verebilirsiniz.\n\n" +
            $"📧 Destek & Öneri E-posta: {DestekEpostaAdresi}\n" +
            "👥 Geliştirici Ekip: Arife Ebrar Üstüner & Efe Can Seymen (Aü Bot)";

        var butonlar = new List<BotSecenekButonuDto>
        {
            new("bugun_ogle", "☀️ Bugünün Öğle Yemeği", baslangicTarihi, OgunTuru.Ogle),
            new("aksam", "🌙 Akşam Yemeği", hedefTarih, OgunTuru.Aksam),
            new("puanlama", "⭐ Puanlama", hedefTarih, hedefOgun)
        };

        return new BotAdimYanitDto(
            Secenek: "yardim",
            Baslik: "Yardım & Ekip İletişim",
            Mesaj: mesaj,
            Tarih: hedefTarih,
            BaslangicTarihi: baslangicTarihi,
            Ogun: hedefOgun,
            OgunAdi: MenuIslemleri.OgunAdi(hedefOgun),
            MenuId: null,
            ToplamKalori: null,
            TatilMi: false,
            Aciklama: null,
            PuanlamaModuMu: false,
            DestekEposta: DestekEpostaAdresi,
            Yemekler: Array.Empty<MenuYemekDto>(),
            SecenekButonlari: butonlar
        );
    }

    // ------------------------------------------------------------------ Yardımcı Metotlar

    private static List<BotSecenekButonuDto> MenuButonlariniOlustur(
        DateOnly hedefTarih,
        DateOnly baslangicTarihi,
        OgunTuru hedefOgun,
        bool puanlanabilirMi,
        bool vejetaryenVarMi,
        bool sonrakiVarMi)
    {
        var butonlar = new List<BotSecenekButonuDto>();

        if (puanlanabilirMi)
            butonlar.Add(new("puanlama", "⭐ Puanlama", hedefTarih, hedefOgun));

        if (hedefOgun != OgunTuru.Ogle)
            butonlar.Add(new("ogle", "☀️ Öğle Yemeği", hedefTarih, OgunTuru.Ogle));

        if (hedefOgun != OgunTuru.Aksam)
            butonlar.Add(new("aksam", "🌙 Akşam Yemeği", hedefTarih, OgunTuru.Aksam));

        if (vejetaryenVarMi && hedefOgun != OgunTuru.Vejetaryen)
            butonlar.Add(new("vejetaryen", "🥗 Vejetaryen Menüsü", hedefTarih, OgunTuru.Vejetaryen));

        if (sonrakiVarMi)
            butonlar.Add(new("ertesi_gun_ogle", "⏭️ Ertesi Günün Öğle Yemeği", hedefTarih, OgunTuru.Ogle));

        // Plan belgesi gereği ileri tarihe geçildikten sonra önceki güne dönüş butonu aktifleşir
        if (hedefTarih > baslangicTarihi)
            butonlar.Add(new("onceki_gun_ogle", "⏮️ Önceki Günün Öğle Yemeği", hedefTarih, OgunTuru.Ogle));

        if (hedefTarih != baslangicTarihi)
            butonlar.Add(new("bugun_ogle", "📅 Bugüne Dön", baslangicTarihi, OgunTuru.Ogle));

        butonlar.Add(new("yardim", "🆘 Yardım", hedefTarih, hedefOgun));

        return butonlar;
    }

    private async Task<(DateOnly Tarih, bool GercekBugunMu)> BaslangicTarihiniBulAsync(CancellationToken ct)
    {
        var bugun = DateOnly.FromDateTime(DateTime.Today);

        if (await _db.Menuler.AsNoTracking().AnyAsync(m => m.Tarih == bugun, ct))
            return (bugun, true);

        // Bugünden sonraki en yakın menü günü varsa onu seç
        var gelecek = await _db.Menuler.AsNoTracking()
            .Where(m => m.Tarih > bugun && m.Ogun == OgunTuru.Ogle)
            .OrderBy(m => m.Tarih)
            .Select(m => (DateOnly?)m.Tarih)
            .FirstOrDefaultAsync(ct);

        if (gelecek.HasValue)
            return (gelecek.Value, false);

        // Yalnızca geçmiş döneme ait Excel menüleri yüklüyse (ör. Ekim/Kasım 2026),
        // "Ertesi Günün Öğle Yemeği" geçişinin de canlı gösterilebilmesi için son 5 gün içinden ilkini seç
        var sonTarihler = await _db.Menuler.AsNoTracking()
            .Where(m => m.Ogun == OgunTuru.Ogle && !m.TatilMi)
            .OrderByDescending(m => m.Tarih)
            .Select(m => m.Tarih)
            .Distinct()
            .Take(5)
            .ToListAsync(ct);

        if (sonTarihler.Count > 0)
            return (sonTarihler[^1], false);

        return (bugun, true);
    }

    private async Task<DateOnly?> SonrakiMenuTarihiniBulAsync(DateOnly aktifTarih, CancellationToken ct)
    {
        var sonrakiOgle = await _db.Menuler.AsNoTracking()
            .Where(m => m.Tarih > aktifTarih && m.Ogun == OgunTuru.Ogle)
            .OrderBy(m => m.Tarih)
            .Select(m => (DateOnly?)m.Tarih)
            .FirstOrDefaultAsync(ct);

        if (sonrakiOgle.HasValue)
            return sonrakiOgle;

        return await _db.Menuler.AsNoTracking()
            .Where(m => m.Tarih > aktifTarih)
            .OrderBy(m => m.Tarih)
            .Select(m => (DateOnly?)m.Tarih)
            .FirstOrDefaultAsync(ct);
    }

    private async Task<DateOnly?> OncekiMenuTarihiniBulAsync(DateOnly aktifTarih, CancellationToken ct)
    {
        var oncekiOgle = await _db.Menuler.AsNoTracking()
            .Where(m => m.Tarih < aktifTarih && m.Ogun == OgunTuru.Ogle)
            .OrderByDescending(m => m.Tarih)
            .Select(m => (DateOnly?)m.Tarih)
            .FirstOrDefaultAsync(ct);

        if (oncekiOgle.HasValue)
            return oncekiOgle;

        return await _db.Menuler.AsNoTracking()
            .Where(m => m.Tarih < aktifTarih)
            .OrderByDescending(m => m.Tarih)
            .Select(m => (DateOnly?)m.Tarih)
            .FirstOrDefaultAsync(ct);
    }

    private Task<Menu?> MenuyuGetirAsync(DateOnly tarih, OgunTuru ogun, CancellationToken ct)
    {
        return _db.Menuler
            .AsNoTracking()
            .Include(m => m.MenuYemekleri)
                .ThenInclude(my => my.Yemek)
                    .ThenInclude(y => y!.Kategori)
            .Include(m => m.MenuYemekleri)
                .ThenInclude(my => my.Yemek)
                    .ThenInclude(y => y!.Degerlendirmeler)
            .FirstOrDefaultAsync(m => m.Tarih == tarih && m.Ogun == ogun, ct);
    }

    private static List<MenuYemekDto> MenuYemekleriniCevir(Menu menu)
    {
        return menu.MenuYemekleri
            .OrderBy(my => my.Sira)
            .Select(my => new MenuYemekDto(
                my.YemekId,
                my.Yemek?.Ad ?? string.Empty,
                my.Yemek?.KategoriId ?? 0,
                my.Yemek?.Kategori?.Ad ?? string.Empty,
                my.Sira,
                my.Yemek?.Kalori,
                my.Yemek != null && my.Yemek.Degerlendirmeler.Any(d => d.Onaylandi)
                    ? Math.Round(my.Yemek.Degerlendirmeler.Where(d => d.Onaylandi).Average(d => (double)d.Puan), 2)
                    : null
            ))
            .ToList();
    }

    private static string NormalizeSecenek(string? secenek)
    {
        var s = (secenek ?? "bugun_ogle").Trim().ToLowerInvariant();
        return s switch
        {
            "" or "bugun" or "bugun_ogle" or "baslangic" => "bugun_ogle",
            "ogle" or "ogle_yemegi" => "ogle",
            "aksam" or "aksam_yemegi" => "aksam",
            "vejetaryen" or "vejetaryen_menusu" => "vejetaryen",
            "ertesi_gun" or "ertesi_gun_ogle" or "sonraki_gun" => "ertesi_gun_ogle",
            "onceki_gun" or "onceki_gun_ogle" => "onceki_gun_ogle",
            "puanlama" or "puanla" => "puanlama",
            "yardim" or "destek" or "iletisim" => "yardim",
            _ => "bugun_ogle"
        };
    }

    private static string OgunKodu(OgunTuru ogun) => ogun switch
    {
        OgunTuru.Aksam => "aksam",
        OgunTuru.Vejetaryen => "vejetaryen",
        _ => "ogle"
    };

    private static string TarihBicimlendir(DateOnly tarih) =>
        tarih.ToDateTime(TimeOnly.MinValue).ToString("dd MMMM yyyy dddd", TrKultur);
}
