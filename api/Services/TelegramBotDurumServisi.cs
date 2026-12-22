namespace AuBot.Api.Services;

/// <summary>
/// TelegramBotBackgroundService'in çalışma durumunu (aktiflik, bot kullanıcı adı, son hata)
/// uygulama boyunca thread-safe olarak takip eden singleton durum servisi.
/// </summary>
public class TelegramBotDurumServisi
{
    private readonly object _kilit = new();

    public bool TokenTanimliMi { get; private set; }
    public bool CalisiyorMu { get; private set; }
    public string? BotKullaniciAdi { get; private set; }
    public DateTime? BaslangicZamani { get; private set; }
    public string? SonHata { get; private set; }

    public void TokenEksikIsaretle()
    {
        lock (_kilit)
        {
            TokenTanimliMi = false;
            CalisiyorMu = false;
            BotKullaniciAdi = null;
            BaslangicZamani = null;
            SonHata = null;
        }
    }

    public void BaslatildiIsaretle(string? botKullaniciAdi)
    {
        lock (_kilit)
        {
            TokenTanimliMi = true;
            CalisiyorMu = true;
            BotKullaniciAdi = botKullaniciAdi;
            BaslangicZamani = DateTime.UtcNow;
            SonHata = null;
        }
    }

    public void HataKaydet(string hata, bool durduruldu = false)
    {
        lock (_kilit)
        {
            TokenTanimliMi = true;
            if (durduruldu)
                CalisiyorMu = false;
            SonHata = hata;
        }
    }

    public void DurdurulduIsaretle()
    {
        lock (_kilit)
        {
            CalisiyorMu = false;
        }
    }
}
