using System.Security.Claims;
using System.Text;
using Microsoft.IdentityModel.Tokens;

namespace AuBot.Api.Services;

/// <summary>
/// JWT imzalama anahtarının User Secrets / ortam değişkenlerinden güvenli okunmasını,
/// minimum 256-bit (32 bayt) uzunluk denetimini ve algoritma kısıtlamasını yönetir (8. Hafta Görevi).
/// </summary>
public static class JwtGuvenlikKontrolu
{
    public const int MinimumAnahtarBaytUzunlugu = 32; // HMAC-SHA256 için en az 256 bit
    private const string GelistirmeYedekAnahtari = "AuBot_Gelistirme_Yedek_Anahtari_UserSecretsIleDegistirin_2026!";

    public sealed record DogrulanmisJwtAyarlari(
        string Anahtar,
        string Issuer,
        string Audience,
        int GecerlilikDakika,
        bool YedekAnahtarKullanildiMi
    );

    /// <summary>
    /// Yapılandırmadan (User Secrets > Ortam Değişkenleri > appsettings) JWT ayarlarını okur ve güvenlik denetiminden geçirir.
    /// Production ortamında zayıf, boş veya geliştirme yedek anahtarı kullanımına izin vermez.
    /// </summary>
    public static DogrulanmisJwtAyarlari AyarlariDogrula(IConfiguration config, IHostEnvironment env)
    {
        var jwtAyar = config.GetSection("Jwt");
        var hamAnahtar = jwtAyar["Key"]?.Trim();
        var yedekKullanildi = false;

        if (string.IsNullOrWhiteSpace(hamAnahtar))
        {
            if (!env.IsDevelopment())
            {
                throw new InvalidOperationException(
                    "Güvenlik hatası: Production ortamında 'Jwt:Key' değeri User Secrets veya ortam değişkeni (Jwt__Key) üzerinden tanımlanmalıdır.");
            }

            hamAnahtar = GelistirmeYedekAnahtari;
            yedekKullanildi = true;
        }
        else if (hamAnahtar == GelistirmeYedekAnahtari)
        {
            if (!env.IsDevelopment())
            {
                throw new InvalidOperationException(
                    "Güvenlik hatası: Production ortamında geliştirme yedek JWT anahtarı kullanılamaz.");
            }
            yedekKullanildi = true;
        }

        var baytUzunlugu = Encoding.UTF8.GetByteCount(hamAnahtar);
        if (baytUzunlugu < MinimumAnahtarBaytUzunlugu)
        {
            throw new InvalidOperationException(
                $"Güvenlik hatası: 'Jwt:Key' HMAC-SHA256 için en az {MinimumAnahtarBaytUzunlugu} bayt (256 bit) uzunluğunda olmalıdır (mevcut: {baytUzunlugu} bayt).");
        }

        var issuer = jwtAyar["Issuer"]?.Trim();
        if (string.IsNullOrWhiteSpace(issuer))
            issuer = "AuBot.Api";

        var audience = jwtAyar["Audience"]?.Trim();
        if (string.IsNullOrWhiteSpace(audience))
            audience = "AuBot.Mobile";

        var gecerlilikDakika = int.TryParse(jwtAyar["ExpireMinutes"], out var dk) ? dk : 1440;
        gecerlilikDakika = Math.Clamp(gecerlilikDakika, 5, 1440);

        return new DogrulanmisJwtAyarlari(
            hamAnahtar,
            issuer,
            audience,
            gecerlilikDakika,
            yedekKullanildi
        );
    }

    /// <summary>
    /// Yalnızca HMAC-SHA256 algoritmasını, geçerli imzayı, süre sonunu, Issuer ve Audience değerlerini zorunlu kılan
    /// sıkılaştırılmış JWT doğrulama parametrelerini üretir.
    /// </summary>
    public static TokenValidationParameters DogrulamaParametreleriOlustur(DogrulanmisJwtAyarlari ayarlar)
    {
        return new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            RequireSignedTokens = true,
            RequireExpirationTime = true,
            ValidAlgorithms = [SecurityAlgorithms.HmacSha256],
            ValidIssuer = ayarlar.Issuer,
            ValidAudience = ayarlar.Audience,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(ayarlar.Anahtar)),
            ClockSkew = TimeSpan.FromSeconds(30),
            RoleClaimType = ClaimTypes.Role,
            NameClaimType = ClaimTypes.Name
        };
    }
}
