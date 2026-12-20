using AuBot.Api.Models;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace AuBot.Api.Data;

/// <summary>
/// Aü Bot uygulaması Entity Framework Core + ASP.NET Core Identity veritabanı bağlamı (SQL Server LocalDB).
/// Kullanıcı/Rol (Identity), Kategori–Yemek (1–N), Menü–Yemek (N–N) ve Değerlendirme ilişkilerini yönetir.
/// </summary>
public class YemekBotDbContext : IdentityDbContext<Kullanici>
{
    public YemekBotDbContext(DbContextOptions<YemekBotDbContext> options) : base(options)
    {
    }

    public DbSet<Kategori> Kategoriler => Set<Kategori>();
    public DbSet<Yemek> Yemekler => Set<Yemek>();
    public DbSet<Menu> Menuler => Set<Menu>();
    public DbSet<MenuYemek> MenuYemekleri => Set<MenuYemek>();
    public DbSet<Degerlendirme> Degerlendirmeler => Set<Degerlendirme>();
    public DbSet<MenuYukleme> MenuYuklemeleri => Set<MenuYukleme>();
    public DbSet<TelegramAbone> TelegramAboneleri => Set<TelegramAbone>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // 1. Kategori – Yemek (1–N İlişkisi)
        modelBuilder.Entity<Yemek>()
            .HasOne(y => y.Kategori)
            .WithMany(k => k.Yemekler)
            .HasForeignKey(y => y.KategoriId)
            .OnDelete(DeleteBehavior.Restrict);

        // 2. Menü – Yemek (N–N Ara Tablo ve Birleşik Birincil Anahtar)
        modelBuilder.Entity<MenuYemek>()
            .HasKey(my => new { my.MenuId, my.YemekId });

        modelBuilder.Entity<MenuYemek>()
            .HasOne(my => my.Menu)
            .WithMany(m => m.MenuYemekleri)
            .HasForeignKey(my => my.MenuId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<MenuYemek>()
            .HasOne(my => my.Yemek)
            .WithMany(y => y.MenuYemekleri)
            .HasForeignKey(my => my.YemekId)
            .OnDelete(DeleteBehavior.Restrict);

        // 3. Aynı tarihte aynı öğünden yalnızca tek bir menü kaydı bulunabilir
        modelBuilder.Entity<Menu>()
            .HasIndex(m => new { m.Tarih, m.Ogun })
            .IsUnique();

        // 4. Değerlendirme ilişkileri (Kullanıcı, Menü ve Yemek)
        modelBuilder.Entity<Degerlendirme>()
            .HasOne(d => d.Kullanici)
            .WithMany(k => k.Degerlendirmeler)
            .HasForeignKey(d => d.KullaniciId)
            .OnDelete(DeleteBehavior.SetNull);

        modelBuilder.Entity<Degerlendirme>()
            .HasOne(d => d.Menu)
            .WithMany(m => m.Degerlendirmeler)
            .HasForeignKey(d => d.MenuId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<Degerlendirme>()
            .HasOne(d => d.Yemek)
            .WithMany(y => y.Degerlendirmeler)
            .HasForeignKey(d => d.YemekId)
            .OnDelete(DeleteBehavior.Restrict);

        // 5. Excel Menü Yükleme geçmişi ilişkileri (Kullanıcı 1–N ve Menü 1–N)
        modelBuilder.Entity<MenuYukleme>()
            .HasOne(my => my.YukleyenKullanici)
            .WithMany(k => k.MenuYuklemeleri)
            .HasForeignKey(my => my.YukleyenKullaniciId)
            .OnDelete(DeleteBehavior.SetNull);

        modelBuilder.Entity<Menu>()
            .HasOne(m => m.MenuYukleme)
            .WithMany(my => my.Menuler)
            .HasForeignKey(m => m.MenuYuklemeId)
            .OnDelete(DeleteBehavior.SetNull);

        // 6. Telegram Aboneleri (Kullanıcı 1–N ve benzersiz ChatId indeksi)
        modelBuilder.Entity<TelegramAbone>()
            .HasIndex(t => t.ChatId)
            .IsUnique();

        modelBuilder.Entity<TelegramAbone>()
            .HasOne(t => t.Kullanici)
            .WithMany(k => k.TelegramAboneleri)
            .HasForeignKey(t => t.KullaniciId)
            .OnDelete(DeleteBehavior.SetNull);

        // 7. Başlangıç (Seed) Verileri: Kategoriler ve Örnek Yemekler
        modelBuilder.Entity<Kategori>().HasData(
            new Kategori { Id = 1, Ad = "Çorba", Sira = 1 },
            new Kategori { Id = 2, Ad = "Ana Yemek", Sira = 2 },
            new Kategori { Id = 3, Ad = "Yardımcı Yemek", Sira = 3 },
            new Kategori { Id = 4, Ad = "Tatlı / Salata / İçecek", Sira = 4 }
        );

        modelBuilder.Entity<Yemek>().HasData(
            new Yemek { Id = 1, Ad = "Mercimek Çorbası", AramaAdi = "mercimek corbasi", KategoriId = 1, Kalori = 180 },
            new Yemek { Id = 2, Ad = "Ezogelin Çorbası", AramaAdi = "ezogelin corbasi", KategoriId = 1, Kalori = 190 },
            new Yemek { Id = 3, Ad = "Orman Kebabı", AramaAdi = "orman kebabi", KategoriId = 2, Kalori = 420 },
            new Yemek { Id = 4, Ad = "Tavuk Sote", AramaAdi = "tavuk sote", KategoriId = 2, Kalori = 380 },
            new Yemek { Id = 5, Ad = "Pirinç Pilavı", AramaAdi = "pirinc pilavi", KategoriId = 3, Kalori = 310 },
            new Yemek { Id = 6, Ad = "Bulgur Pilavı", AramaAdi = "bulgur pilavi", KategoriId = 3, Kalori = 290 },
            new Yemek { Id = 7, Ad = "Ayran", AramaAdi = "ayran", KategoriId = 4, Kalori = 110 },
            new Yemek { Id = 8, Ad = "Kemalpaşa Tatlısı", AramaAdi = "kemalpasa tatlisi", KategoriId = 4, Kalori = 310 }
        );
    }
}
