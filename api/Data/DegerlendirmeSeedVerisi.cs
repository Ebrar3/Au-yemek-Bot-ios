using AuBot.Api.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace AuBot.Api.Data;

/// <summary>
/// 6. Hafta gösterimi ve popüler yemek istatistikleri için veritabanında hiç değerlendirme yoksa
/// birkaç örnek öğrenci puanı ve yorumu (onaylı ve onay bekleyen) ekler.
/// </summary>
public static class DegerlendirmeSeedVerisi
{
    public static async Task OrnekDegerlendirmeleriOlusturAsync(IServiceProvider servisler)
    {
        var db = servisler.GetRequiredService<YemekBotDbContext>();
        if (await db.Degerlendirmeler.AnyAsync())
            return;

        var userManager = servisler.GetRequiredService<UserManager<Kullanici>>();
        var ogrenci = await userManager.FindByEmailAsync("ogrenci@ankara.edu.tr");
        var yonetici = await userManager.FindByEmailAsync("admin@ankara.edu.tr");

        var menuler = await db.Menuler
            .Include(m => m.MenuYemekleri)
            .Where(m => !m.TatilMi && m.MenuYemekleri.Any())
            .OrderByDescending(m => m.Tarih)
            .Take(4)
            .ToListAsync();

        if (menuler.Count == 0)
            return;

        var ilkMenu = menuler[0];
        var yemekIdleri = ilkMenu.MenuYemekleri
            .OrderBy(my => my.Sira)
            .Select(my => my.YemekId)
            .ToList();

        if (yemekIdleri.Count == 0)
            return;

        var simdi = DateTime.UtcNow;
        var ornekler = new List<Degerlendirme>();

        void Ekle(int menuId, int yemekId, string? kullaniciId, int puan, string yorum, int saatOnce, bool onaylandi = true)
        {
            ornekler.Add(new Degerlendirme
            {
                MenuId = menuId,
                YemekId = yemekId,
                KullaniciId = kullaniciId,
                Puan = puan,
                Yorum = yorum,
                Tarih = simdi.AddHours(-saatOnce),
                Onaylandi = onaylandi
            });
        }

        Ekle(ilkMenu.Id, yemekIdleri[0], ogrenci?.Id, 5, "Sıcak ve kıvamı çok güzeldi, elinize sağlık.", 26);
        if (yemekIdleri.Count > 1)
            Ekle(ilkMenu.Id, yemekIdleri[1], ogrenci?.Id, 4, "Porsiyonu doyurucuydu, biraz daha sıcak olabilirdi.", 24);
        if (yemekIdleri.Count > 2)
            Ekle(ilkMenu.Id, yemekIdleri[2], ogrenci?.Id, 3, "Ortalama bir lezzetti, fena değil.", 20);
        if (yemekIdleri.Count > 3)
            Ekle(ilkMenu.Id, yemekIdleri[3], ogrenci?.Id, 5, "Çok beğendim, sık sık çıkmalı.", 18);

        if (menuler.Count > 1)
        {
            var ikinciMenu = menuler[1];
            var ikinciYemekler = ikinciMenu.MenuYemekleri.OrderBy(my => my.Sira).Select(my => my.YemekId).ToList();
            if (ikinciYemekler.Count > 0)
                Ekle(ikinciMenu.Id, ikinciYemekler[0], yonetici?.Id, 4, "Lezzeti dengeli ve güzeldi.", 12);
            if (ikinciYemekler.Count > 1)
                Ekle(ikinciMenu.Id, ikinciYemekler[1], ogrenci?.Id, 2, "Bugün biraz tuzluydu, geliştirilebilir.", 6, onaylandi: false);
        }

        db.Degerlendirmeler.AddRange(ornekler);
        await db.SaveChangesAsync();
    }
}
