# 🍽️ Aü Bot – Etkileşimli Bot Destekli Yemekhane Menü ve Değerlendirme Mobil Uygulaması

**BLM4587 – iOS ile Mobil Uygulama Geliştirme I (Flutter) | Dönem Projesi (2026–2027 Güz)**

> 🔗 **Google Drive Klasörü (Haftalık Videolar & Belgeler):** https://drive.google.com/drive/folders/1ztHWc15BiB4d6YKkUulbMzqFPwshkLb2  
> 🔗 **GitHub Deposu:** https://github.com/Ebrar3/Au-yemek-Bot-ios

Ankara Üniversitesi öğrencilerinin ve personelinin aylık yemekhane menülerine (**Öğle, Akşam ve Vejetaryen**) mobil cihazlarından hızlıca ulaşmasını, yemekleri puanlamasını, seçenek/buton tabanlı etkileşimli sohbet botu üzerinden menü sorgulamasını ve yemekhane yöneticilerinin Excel listeleri ile menü/yemek/kategori kayıtlarını güvenli biçimde yönetmesini sağlayan **Flutter** mobil uygulaması ve **ASP.NET Core Web API** projesidir.

---

## 👥 Grup Bilgileri ve Liderlik Dağılımı

- **Grup Adı:** Aü Bot (2 Kişilik Ekip)
- **Drive Klasörü:** [aü bot-ios – Haftalık Videolar ve Proje Dosyaları](https://drive.google.com/drive/folders/1ztHWc15BiB4d6YKkUulbMzqFPwshkLb2)

| Ad Soyad | Öğrenci No | GitHub | Lider Olduğu Haftalar |
|---|---|---|---|
| **Arife Ebrar Üstüner** | 23291207 | [@Ebrar3](https://github.com/Ebrar3) | 1., 2., 3. ve 4. haftalar |
| **Efe Can Seymen** | 23291006 | [@efecanseymen](https://github.com/efecanseymen) | 5., 6., 7., 8. ve 9. haftalar |

---

## 📌 Proje İlerleme Durumu (9 Haftalık Plan)

- [x] **1. Hafta:** GitHub deposu, `.gitignore`, Google Drive klasörü, `/api` (.NET 10 Web API) ve `/mobile` (Flutter Material 3) proje iskeletleri, 6 sekmeli navigasyon yapısı.
- [x] **2. Hafta:** Entity Framework Core (Code-First) + SQL Server LocalDB (`AuBotIos`), `Kategori–Yemek (1–N)` ve `Menu–Yemek (N–N)` ilişkileri, ilk migration & seed verileri, `Kategoriler` ve `Yemekler` CRUD + validasyon, Swagger, Flutter `ApiService` bağlantısı.
- [x] **3. Hafta:** `MenulerController` tam CRUD, `ClosedXML` ile aylık Excel menü ayrıştırma (kalori ayıklama, resmi tatil algılama, baskın aya göre hatalı tarih düzeltme), Flutter Günlük Menü ve Aylık Yemek Takvimi ekranları, **Ekim & Kasım 2026 (Öğle / Akşam / Vejetaryen)** menü entegrasyonu.
- [x] **4. Hafta:** ASP.NET Core Identity + JWT Bearer kimlik doğrulama (`/api/auth/register`, `/api/auth/login`, `/api/auth/me`), `Yönetici` / `Öğrenci` rolleri, tüm yönetim CRUD uç noktalarında `[Authorize(Roles = "Yönetici")]` koruması, Flutter Giriş/Kayıt ekranları ve Yönetici Paneli rol kilidi.
- [x] **5. Hafta (Görev 1 – Arife):** Mobil uygulamada yalnızca Yönetici rolüne açık **Menü Yönetimi (CRUD)** ve **Yemek & Kategori Yönetimi (CRUD)** ekranları, tam form doğrulamaları ve JWT Bearer entegrasyonu.
- [x] **5. Hafta (Görev 2 – Efe):** `MenuYuklemeleri` tablosu/migration'ı, geçmiş yükleme uç noktası (`/api/menuler/excel-yuklemeleri`) ve mobil yönetim panelinden aylık Excel menü dosyası yükleme ekranı (`AdminExcelUploadScreen`).
- [x] **6. Hafta:** `Degerlendirmeler` API uç noktaları (1–5 puan, yorum, ortalama puan, moderasyon) ve Flutter Puanlama / En Beğenilen Yemekler / Yorum Moderasyonu ekranlarının canlı bağlantısı.
- [x] **7. Hafta (Görev 1 – Efe):** Seçenek/buton tabanlı `BotServisi` ve `/api/bot/adim` uç noktası (varsayılan Bugün Öğle, Akşam/Vejetaryen geçişi, Ertesi/Önceki Gün Öğle geçiş mantığı, Puanlama ve Yardım/e-posta desteği).
- [ ] **7. Hafta (Görev 2 – Arife):** Flutter uygulamasında seçenek butonlarıyla çalışan etkileşimli Sohbet Botu ekranı (`BotScreen`), sohbet içinden hızlı puanlama ve Yardım butonu.
- [x] **8. Hafta (Görev 1 – Efe):** Telegram Bot API (`Telegram.Bot`) Inline Keyboard entegrasyonu (`TelegramBotServisi`, `TelegramBotBackgroundService`, `TelegramAboneleri` tablosu/migration'ı, User Secrets token yönetimi ve `/api/telegram` durum/test uç noktaları).
- [ ] **8. Hafta (Görev 2 – Arife):** Mobil yönetim panelinde puan/memnuniyet istatistik grafikleri (`fl_chart`) ve Web API güvenlik kontrolleri.
- [ ] **9. Hafta:** Responsive kontroller, uçtan uca testler ve final gösterim hazırlığı.

---

## 🛠️ Kullanılan Teknolojiler ve Mimari

| Katman | Teknoloji / Kütüphane | Açıklama |
|---|---|---|
| **Mobil Uygulama** | Flutter 3.47+ (Dart, Material 3) | iOS, Android ve Web uyumlu arayüz (`http`, `ChangeNotifier` / `ListenableBuilder`, `FutureBuilder`) |
| **Web API (Backend)** | ASP.NET Core Web API (`.NET 10`) | RESTful JSON uç noktaları, DTO doğrulama (`Data Annotations` & `IValidatableObject`) |
| **Veritabanı & ORM** | MS SQL Server LocalDB (`AuBotIos`) & EF Core | Code-First şema, Migration geçmişi, Fluent API (`1–N`, `N–N`, `Unique Index`) |
| **Kimlik & Güvenlik** | ASP.NET Core Identity + JWT Bearer (`HmacSha256`) | Hashlenmiş parolalar, `Yönetici` / `Öğrenci` rol bazlı yetkilendirme (`[Authorize]`) |
| **Excel İşleme** | `ClosedXML` | Üniversite aylık `.xlsx` menülerini ayrıştırma, tatil ve tarih hatası tespiti |
| **API Dokümantasyonu** | `Swashbuckle.AspNetCore` (Swagger / OpenAPI) | JWT Bearer `Authorize` destekli canlı API test arayüzü |
| **Harici API (Planlanan)** | Telegram Bot API (`Telegram.Bot`) | Inline Keyboard butonlu yemekhane botu |

---

## 📂 Klasör Yapısı

```text
Au-Yemek-Bot-ios/
├── api/                         # ASP.NET Core Web API (.NET 10)
│   ├── Controllers/             # Auth, Kategoriler, Yemekler, Menuler, Bot uç noktaları
│   ├── Data/                    # YemekBotDbContext (EF Core + Identity) ve IdentitySeedVerisi
│   ├── Dtos/                    # İstek/yanıt veri transfer nesneleri ve doğrulama kuralları
│   ├── Migrations/              # EF Core Code-First veritabanı migration dosyaları
│   ├── Models/                  # Kategori, Yemek, Menu, MenuYemek, Degerlendirme, Kullanici, Roller
│   ├── Services/                # ExcelMenuServisi, MenuIslemleri, MetinYardimcisi, JwtTokenServisi
│   ├── appsettings.json         # SQL Server LocalDB (AuBotIos) ve JWT yapılandırması
│   └── Program.cs               # DI, Identity, JWT, Swagger, CORS, otomatik migration & Excel seed
├── mobile/                      # Flutter Mobil Uygulaması (Material 3)
│   └── lib/
│       ├── config/              # api_config.dart (API kök URL ayarları)
│       ├── models/              # kategori, yemek, menu (OgunTuru), auth_kullanici, degerlendirme
│       ├── services/            # api_service.dart (CRUD + JWT), auth_service.dart (ChangeNotifier)
│       ├── screens/             # Günlük Menü, Aylık Takvim, Giriş, Kayıt, Yönetici CRUD Ekranları, Bot, Popüler
│       └── main.dart            # AuBotApp ve 6 sekmeli MainShell
├── OrnekMenuler/                # Ankara Üniversitesi Ekim & Kasım 2026 Excel menüleri (Öğle, Akşam, Vejetaryen)
└── README.md
```

---

## 🗄️ Veritabanı Tasarımı (`AuBotIos`)

- **`Kategoriler` (1) — (N) `Yemekler`:** 4 temel kategori (*Çorba, Ana Yemek, Yardımcı Yemek, Tatlı / Salata / İçecek*). Bağlı yemeği olan kategori silinemez (`DeleteBehavior.Restrict`).
- **`Menuler` (N) — (N) `Yemekler` (`MenuYemekleri` ara tablosu):** `(MenuId, YemekId)` birleşik birincil anahtarı ile tanımlıdır.
- **`Menuler` benzersizlik kuralı:** `(Tarih, Ogun)` üzerinde `Unique Index` bulunur (`Ogun`: `1 = Öğle`, `2 = Akşam`, `3 = Vejetaryen`).
- **`AspNetUsers` / `AspNetRoles` / `AspNetUserRoles`:** ASP.NET Core Identity ile `Yönetici` ve `Öğrenci` rolleri.
- **`Degerlendirmeler`:** Kullanıcı, Menü ve Yemek tablolarına bağlı 1–5 puan ve yorum tablosu.

---

## 🚀 Kurulum ve Çalıştırma Adımları

### 1. Depoyu Klonlayın
```bash
git clone https://github.com/Ebrar3/Au-yemek-Bot-ios.git
cd Au-Yemek-Bot-ios
```

### 2. Web API (Backend) Kurulumu ve Çalıştırma
**Gereksinimler:** `.NET 10 SDK` ve `SQL Server LocalDB` (`sqllocaldb info` çıktısında `MSSQLLocalDB` görünmelidir).

```bash
# 1) Depo kök klasöründe dotnet-ef aracını yükle
dotnet tool restore

# 2) Veritabanını (AuBotIos) oluştur ve migration'ları uygula
cd api
dotnet tool run dotnet-ef database update

# 3) Web API sunucusunu başlat
dotnet run --launch-profile http
```

- **API Adresi:** `http://localhost:5000`
- **Swagger UI:** `http://localhost:5000/swagger`
- **Veritabanı Bağlantısı (`api/appsettings.json`):** `Server=(localdb)\mssqllocaldb;Database=AuBotIos;Trusted_Connection=True;MultipleActiveResultSets=true`
- **Otomatik Başlangıç Verileri:** API ilk kez çalıştığında bekleyen migration'ları uygular, `Yönetici` / `Öğrenci` rollerini ve test hesaplarını ekler, `OrnekMenuler/` klasöründeki Ekim ve Kasım 2026 Öğle, Akşam ve Vejetaryen Excel dosyalarını otomatik olarak veritabanına aktarır.

### 3. Mobil Uygulama (Flutter) Kurulumu ve Çalıştırma
**Gereksinimler:** Flutter `3.24+` (Test edilen sürüm: Flutter `3.47`, Dart `3.13`).

API adresini çalıştırdığınız ortama göre `mobile/lib/config/api_config.dart` dosyasından seçebilirsiniz:
- **Chrome (Web) / iOS Simülatör:** `http://localhost:5000/api` *(varsayılan)*
- **Android Emülatör:** `http://10.0.2.2:5000/api`

```bash
cd mobile
flutter pub get
flutter run -d chrome
# Android emülatörde çalıştırmak için: flutter run
```

---

## 🔐 Hazır Test (Demo) Hesapları

| Rol | E-posta | Şifre | Yetki Kapsamı |
|---|---|---|---|
| **Yönetici** | `admin@ankara.edu.tr` | `Admin123!` | Tüm yönetim ekranları (Menü, Yemek, Kategori CRUD, Excel yükleme) + korumalı API uç noktaları |
| **Öğrenci** | `ogrenci@ankara.edu.tr` | `Ogrenci123!` | Günlük/aylık menü görüntüleme, profil/JWT doğrulama (Yönetim ekranlarına ve API yazma uçlarına erişemez – `403 Forbidden`) |

---

## 📡 Web API Uç Noktaları

| Grup | Metot | Uç Nokta | Yetki | Açıklama |
|---|---|---|---|---|
| **Auth** | `POST` | `/api/auth/register` | Herkese Açık | Yeni öğrenci kaydı (`Öğrenci` rolü + JWT) |
| **Auth** | `POST` | `/api/auth/login` | Herkese Açık | Giriş kontrolü ve JWT Bearer token üretimi |
| **Auth** | `GET` | `/api/auth/me` | 🔒 Giriş Gerekli (JWT) | Aktif kullanıcının profil ve rol bilgisi |
| **Auth** | `GET` | `/api/auth/roller` | Herkese Açık | Sistemdeki rolleri listeler |
| **Menüler** | `GET` | `/api/menuler?yil=&ay=&ogun=` | Herkese Açık | Aylık menü listesi (`ogun`: `1` Öğle, `2` Akşam, `3` Vejetaryen) |
| **Menüler** | `GET` | `/api/menuler/bugun?ogun=&tarih=` | Herkese Açık | Seçilen tarih ve öğünün menüsü |
| **Menüler** | `POST / PUT / DELETE` | `/api/menuler` / `/api/menuler/{id}` | 🛡️ Yalnızca Yönetici | Menü ekleme, güncelleme, silme |
| **Menüler** | `POST` | `/api/menuler/excel-yukle` | 🛡️ Yalnızca Yönetici | `multipart/form-data` ile aylık `.xlsx` menü içe aktarma ve `MenuYuklemeleri` kaydı |
| **Menüler** | `GET` | `/api/menuler/excel-yuklemeleri` | 🛡️ Yalnızca Yönetici | Geçmiş Excel menü yükleme kayıtları ve uyarı geçmişi |
| **Yemekler** | `GET` | `/api/yemekler?kategoriId=&ara=` | Herkese Açık | Yemek listeleme, kategori filtresi ve Türkçe duyarsız arama |
| **Yemekler** | `POST / PUT / DELETE` | `/api/yemekler` / `/api/yemekler/{id}` | 🛡️ Yalnızca Yönetici | Yemek ekleme, güncelleme, silme (kullanımdaysa `409 Conflict`) |
| **Kategoriler** | `GET` | `/api/kategoriler` | Herkese Açık | Kategorileri yemek sayısıyla listeler |
| **Kategoriler** | `POST / PUT / DELETE` | `/api/kategoriler` / `/api/kategoriler/{id}` | 🛡️ Yalnızca Yönetici | Kategori ekleme, güncelleme, silme (bağlı yemek varsa `409 Conflict`) |
| **Değerlendirmeler** | `GET` | `/api/degerlendirmeler/yemek/{yemekId}` | Herkese Açık | Seçili yemeğin onaylanmış öğrenci puan ve yorumları |
| **Değerlendirmeler** | `POST` | `/api/degerlendirmeler` | 🔒 Giriş Gerekli (JWT) | Menüdeki yemeğe 1–5 puan ve yorum ekleme |
| **Değerlendirmeler** | `GET` | `/api/degerlendirmeler/istatistikler` | Herkese Açık | En beğenilen ve en az beğenilen yemek sıralaması |
| **Değerlendirmeler** | `GET / PUT / DELETE` | `/api/degerlendirmeler/moderasyon`, `/{id}/onay`, `/{id}` | 🛡️ Yalnızca Yönetici | Öğrenci yorum moderasyonu (listeleme, onay/iptal, silme) |
| **Bot** | `GET` | `/api/bot/adim?secenek=&tarih=&ogun=` | Herkese Açık | Seçenek/buton tabanlı etkileşimli bot adımı (`BotServisi`) |
| **Bot** | `GET` | `/api/bot/secenekler` | Herkese Açık | Desteklenen bot seçenek kodlarını listeler |
| **Telegram** | `GET` | `/api/telegram/durum` | Herkese Açık | Telegram Bot arka plan servisi durumu ve abone özeti |
| **Telegram** | `GET` | `/api/telegram/aboneler` | 🛡️ Yalnızca Yönetici | `TelegramAboneleri` tablosundaki aboneleri listeler |
| **Telegram** | `POST` | `/api/telegram/test-callback` | Herkese Açık | Telegram komut ve Inline Keyboard callback akışını simüle eder |

---

## 🌿 Git Branch ve Pull Request (PR) Çalışma Akışı

5. haftadan itibaren ekip içi geliştirmeler doğrudan `main` dalı yerine **özellik dalları (feature branches)** ve **Pull Request (PR)** incelemesi ile yürütülmektedir:

1. Güncel `main` dalından görev odaklı yeni bir dal açılır:
   ```bash
   git checkout main
   git pull origin main
   git checkout -b feature/hafta5-excel-yukleme   # veya docs/..., fix/...
   ```
2. Geliştirme tamamlandıktan sonra testler (`dotnet build`, `flutter analyze`) çalıştırılır, değişiklikler commitlenip uzak dala gönderilir:
   ```bash
   git push -u origin feature/hafta5-excel-yukleme
   ```
3. GitHub üzerinden `main` dalına **Pull Request (PR)** açılır; diğer ekip üyesi değişiklikleri gözden geçirip onayladıktan sonra `main` dalına birleştirilir (*Merge*).
