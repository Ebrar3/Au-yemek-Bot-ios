using System.Security.Claims;
using AuBot.Api.Data;
using AuBot.Api.Dtos;
using AuBot.Api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace AuBot.Api.Controllers;

/// <summary>
/// Yemek puanlama (1–5), öğrenci yorum ekleme, ortalama puan istatistikleri
/// ve yönetici yorum moderasyonu uç noktaları (6. Hafta Görevi).
/// </summary>
[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public class DegerlendirmelerController : ControllerBase
{
    private readonly YemekBotDbContext _db;
    private readonly UserManager<Kullanici> _userManager;

    public DegerlendirmelerController(YemekBotDbContext db, UserManager<Kullanici> userManager)
    {
        _db = db;
        _userManager = userManager;
    }

    // GET: api/degerlendirmeler/yemek/5
    /// <summary>
    /// Belirli bir yemeğe ait onaylanmış öğrenci puanlarını ve yorumlarını listeler.
    /// </summary>
    [HttpGet("yemek/{yemekId:int}")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(IEnumerable<DegerlendirmeDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<IEnumerable<DegerlendirmeDto>>> GetYemekDegerlendirmeleri(int yemekId)
    {
        var liste = await _db.Degerlendirmeler
            .AsNoTracking()
            .Where(d => d.YemekId == yemekId && d.Onaylandi)
            .OrderByDescending(d => d.Tarih)
            .ThenByDescending(d => d.Id)
            .Select(d => new DegerlendirmeDto(
                d.Id,
                d.KullaniciId,
                d.Kullanici != null ? d.Kullanici.AdSoyad : "Öğrenci",
                d.MenuId,
                d.YemekId,
                d.Yemek != null ? d.Yemek.Ad : string.Empty,
                d.Puan,
                d.Yorum,
                d.Tarih,
                d.Onaylandi
            ))
            .ToListAsync();

        return Ok(liste);
    }

    // GET: api/degerlendirmeler/5
    [HttpGet("{id:int}")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(DegerlendirmeDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<DegerlendirmeDto>> GetById(int id)
    {
        var kayit = await _db.Degerlendirmeler
            .AsNoTracking()
            .Where(d => d.Id == id)
            .Select(d => new DegerlendirmeDto(
                d.Id,
                d.KullaniciId,
                d.Kullanici != null ? d.Kullanici.AdSoyad : "Öğrenci",
                d.MenuId,
                d.YemekId,
                d.Yemek != null ? d.Yemek.Ad : string.Empty,
                d.Puan,
                d.Yorum,
                d.Tarih,
                d.Onaylandi
            ))
            .FirstOrDefaultAsync();

        return kayit is null
            ? NotFound(new { Mesaj = $"Id={id} olan değerlendirme bulunamadı." })
            : Ok(kayit);
    }

    // POST: api/degerlendirmeler
    /// <summary>
    /// Oturum açmış kullanıcının bir menüdeki yemeğe 1–5 arası puan ve isteğe bağlı yorum eklemesini sağlar.
    /// </summary>
    [HttpPost]
    [Authorize]
    [ProducesResponseType(typeof(DegerlendirmeDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<DegerlendirmeDto>> Create([FromBody] DegerlendirmeOlusturDto dto)
    {
        var kullaniciId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrWhiteSpace(kullaniciId))
            return Unauthorized(new { Mesaj = "Değerlendirme yapmak için giriş yapmalısınız." });

        var yemek = await _db.Yemekler.AsNoTracking().FirstOrDefaultAsync(y => y.Id == dto.YemekId);
        if (yemek is null)
            return NotFound(new { Mesaj = $"Id={dto.YemekId} olan yemek bulunamadı." });

        var menuVarMi = await _db.Menuler.AsNoTracking().AnyAsync(m => m.Id == dto.MenuId);
        if (!menuVarMi)
            return NotFound(new { Mesaj = $"Id={dto.MenuId} olan menü bulunamadı." });

        var mukerrer = await _db.Degerlendirmeler.AnyAsync(d =>
            d.KullaniciId == kullaniciId && d.MenuId == dto.MenuId && d.YemekId == dto.YemekId);
        if (mukerrer)
            return Conflict(new { Mesaj = "Bu menüdeki bu yemeği zaten değerlendirdiniz." });

        var temizYorum = string.IsNullOrWhiteSpace(dto.Yorum) ? null : dto.Yorum.Trim();

        var degerlendirme = new Degerlendirme
        {
            KullaniciId = kullaniciId,
            MenuId = dto.MenuId,
            YemekId = dto.YemekId,
            Puan = dto.Puan,
            Yorum = temizYorum,
            Tarih = DateTime.UtcNow,
            Onaylandi = true
        };

        _db.Degerlendirmeler.Add(degerlendirme);
        await _db.SaveChangesAsync();

        var kullanici = await _userManager.FindByIdAsync(kullaniciId);
        var sonuc = new DegerlendirmeDto(
            degerlendirme.Id,
            degerlendirme.KullaniciId,
            kullanici?.AdSoyad ?? User.FindFirstValue("adSoyad") ?? "Öğrenci",
            degerlendirme.MenuId,
            degerlendirme.YemekId,
            yemek.Ad,
            degerlendirme.Puan,
            degerlendirme.Yorum,
            degerlendirme.Tarih,
            degerlendirme.Onaylandi
        );

        return CreatedAtAction(nameof(GetById), new { id = degerlendirme.Id }, sonuc);
    }

    // GET: api/degerlendirmeler/istatistikler?limit=10
    /// <summary>
    /// Onaylanmış değerlendirmelere göre en beğenilen ve en az beğenilen yemeklerin puan ortalamalarını döndürür.
    /// </summary>
    [HttpGet("istatistikler")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(PopulerYemeklerDto), StatusCodes.Status200OK)]
    public async Task<ActionResult<PopulerYemeklerDto>> GetIstatistikler([FromQuery] int limit = 10)
    {
        var sinir = Math.Clamp(limit, 1, 50);

        var puanliYemekler = await _db.Yemekler
            .AsNoTracking()
            .Where(y => y.Degerlendirmeler.Any(d => d.Onaylandi))
            .Select(y => new YemekPuanIstatistikDto(
                y.Id,
                y.Ad,
                y.KategoriId,
                y.Kategori != null ? y.Kategori.Ad : string.Empty,
                y.Kalori,
                Math.Round(y.Degerlendirmeler.Where(d => d.Onaylandi).Average(d => (double)d.Puan), 2),
                y.Degerlendirmeler.Count(d => d.Onaylandi)
            ))
            .ToListAsync();

        var enBegenilenler = puanliYemekler
            .OrderByDescending(x => x.OrtalamaPuan)
            .ThenByDescending(x => x.DegerlendirmeSayisi)
            .ThenBy(x => x.YemekAdi)
            .Take(sinir)
            .ToList();

        var enAzBegenilenler = puanliYemekler
            .OrderBy(x => x.OrtalamaPuan)
            .ThenByDescending(x => x.DegerlendirmeSayisi)
            .ThenBy(x => x.YemekAdi)
            .Take(sinir)
            .ToList();

        return Ok(new PopulerYemeklerDto(enBegenilenler, enAzBegenilenler));
    }

    // GET: api/degerlendirmeler/yonetim-ozeti
    /// <summary>
    /// Yönetici panelindeki fl_chart memnuniyet grafikleri için özet KPI, yıldız dağılımı,
    /// kategori ortalamaları ve günlük puan trendi verilerini döndürür (8. Hafta Görevi).
    /// </summary>
    [HttpGet("yonetim-ozeti")]
    [Authorize(Roles = Roller.Yonetici)]
    [ProducesResponseType(typeof(YonetimIstatistikOzetiDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<YonetimIstatistikOzetiDto>> GetYonetimOzeti()
    {
        var tumKayitlar = await _db.Degerlendirmeler
            .AsNoTracking()
            .Select(d => new
            {
                d.Puan,
                d.Onaylandi,
                d.Tarih,
                d.YemekId,
                YemekAdi = d.Yemek != null ? d.Yemek.Ad : string.Empty,
                KategoriId = d.Yemek != null ? d.Yemek.KategoriId : 0,
                KategoriAdi = d.Yemek != null && d.Yemek.Kategori != null ? d.Yemek.Kategori.Ad : string.Empty,
                KategoriSira = d.Yemek != null && d.Yemek.Kategori != null ? d.Yemek.Kategori.Sira : 99,
                Kalori = d.Yemek != null ? d.Yemek.Kalori : null
            })
            .ToListAsync();

        var toplam = tumKayitlar.Count;
        var onaylilar = tumKayitlar.Where(x => x.Onaylandi).ToList();
        var onayliSayisi = onaylilar.Count;
        var bekleyenSayisi = toplam - onayliSayisi;
        var genelOrtalama = onayliSayisi > 0
            ? Math.Round(onaylilar.Average(x => (double)x.Puan), 2)
            : 0.0;

        var puanDagilimi = Enumerable.Range(1, 5)
            .Select(p => new PuanDagilimDto(p, onaylilar.Count(x => x.Puan == p)))
            .ToList();

        var kategoriOrtalamalari = onaylilar
            .GroupBy(x => new { x.KategoriId, x.KategoriAdi, x.KategoriSira })
            .OrderBy(g => g.Key.KategoriSira)
            .Select(g => new KategoriPuanIstatistikDto(
                g.Key.KategoriId,
                g.Key.KategoriAdi,
                Math.Round(g.Average(x => (double)x.Puan), 2),
                g.Count()
            ))
            .ToList();

        var gunlukTrend = onaylilar
            .GroupBy(x => DateOnly.FromDateTime(x.Tarih))
            .OrderBy(g => g.Key)
            .TakeLast(14)
            .Select(g => new GunlukPuanTrendDto(
                g.Key,
                Math.Round(g.Average(x => (double)x.Puan), 2),
                g.Count()
            ))
            .ToList();

        var yemekIstatistikleri = onaylilar
            .GroupBy(x => new { x.YemekId, x.YemekAdi, x.KategoriId, x.KategoriAdi, x.Kalori })
            .Select(g => new YemekPuanIstatistikDto(
                g.Key.YemekId,
                g.Key.YemekAdi,
                g.Key.KategoriId,
                g.Key.KategoriAdi,
                g.Key.Kalori,
                Math.Round(g.Average(x => (double)x.Puan), 2),
                g.Count()
            ))
            .ToList();

        var enBegenilenler = yemekIstatistikleri
            .OrderByDescending(x => x.OrtalamaPuan)
            .ThenByDescending(x => x.DegerlendirmeSayisi)
            .Take(5)
            .ToList();

        var enAzBegenilenler = yemekIstatistikleri
            .OrderBy(x => x.OrtalamaPuan)
            .ThenByDescending(x => x.DegerlendirmeSayisi)
            .Take(5)
            .ToList();

        return Ok(new YonetimIstatistikOzetiDto(
            toplam,
            onayliSayisi,
            bekleyenSayisi,
            genelOrtalama,
            yemekIstatistikleri.Count,
            puanDagilimi,
            kategoriOrtalamalari,
            gunlukTrend,
            enBegenilenler,
            enAzBegenilenler
        ));
    }

    // GET: api/degerlendirmeler/moderasyon?onaylandi=
    /// <summary>
    /// Yönetici moderasyon paneli için tüm öğrenci değerlendirmelerini (isteğe bağlı onay filtresiyle) listeler.
    /// </summary>
    [HttpGet("moderasyon")]
    [Authorize(Roles = Roller.Yonetici)]
    [ProducesResponseType(typeof(IEnumerable<DegerlendirmeDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IEnumerable<DegerlendirmeDto>>> GetModerasyonListesi([FromQuery] bool? onaylandi = null)
    {
        var sorgu = _db.Degerlendirmeler.AsNoTracking().AsQueryable();

        if (onaylandi.HasValue)
            sorgu = sorgu.Where(d => d.Onaylandi == onaylandi.Value);

        var liste = await sorgu
            .OrderByDescending(d => d.Tarih)
            .ThenByDescending(d => d.Id)
            .Select(d => new DegerlendirmeDto(
                d.Id,
                d.KullaniciId,
                d.Kullanici != null ? d.Kullanici.AdSoyad : "Öğrenci",
                d.MenuId,
                d.YemekId,
                d.Yemek != null ? d.Yemek.Ad : string.Empty,
                d.Puan,
                d.Yorum,
                d.Tarih,
                d.Onaylandi
            ))
            .ToListAsync();

        return Ok(liste);
    }

    // PUT: api/degerlendirmeler/5/onay
    /// <summary>
    /// Yöneticinin bir öğrenci değerlendirmesini onaylamasını veya onayını kaldırmasını sağlar.
    /// </summary>
    [HttpPut("{id:int}/onay")]
    [Authorize(Roles = Roller.Yonetici)]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateOnay(int id, [FromBody] DegerlendirmeOnayDto dto)
    {
        var degerlendirme = await _db.Degerlendirmeler.FindAsync(id);
        if (degerlendirme is null)
            return NotFound(new { Mesaj = $"Id={id} olan değerlendirme bulunamadı." });

        degerlendirme.Onaylandi = dto.Onaylandi;
        await _db.SaveChangesAsync();

        return NoContent();
    }

    // DELETE: api/degerlendirmeler/5
    /// <summary>
    /// Yöneticinin uygunsuz bir öğrenci yorumunu kalıcı olarak silmesini sağlar.
    /// </summary>
    [HttpDelete("{id:int}")]
    [Authorize(Roles = Roller.Yonetici)]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Delete(int id)
    {
        var degerlendirme = await _db.Degerlendirmeler.FindAsync(id);
        if (degerlendirme is null)
            return NotFound(new { Mesaj = $"Id={id} olan değerlendirme bulunamadı." });

        _db.Degerlendirmeler.Remove(degerlendirme);
        await _db.SaveChangesAsync();

        return NoContent();
    }
}
