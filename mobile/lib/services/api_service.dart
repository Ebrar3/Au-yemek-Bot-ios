import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/bot_adim.dart';
import '../models/degerlendirme.dart';
import '../models/excel_yukleme.dart';
import '../models/kategori.dart';
import '../models/menu.dart';
import '../models/yemek.dart';
import 'auth_service.dart';

/// Web API ile konuşan tek sınıf. Ekranlar veritabanına değil, buraya bağlanır.
/// Yönetici CRUD istekleri (POST, PUT, DELETE) otomatik olarak JWT Bearer başlığıyla gönderilir.
class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static const _zamanAsimi = Duration(seconds: 10);

  /// API'den dönen hata gövdesini (mesaj veya validation errors) okunaklı Türkçe metne çevirir.
  String _hataMesajiniCoz(http.Response response) {
    if (response.statusCode == 401) {
      return 'Oturum süresi doldu veya giriş yapılmadı (401). Lütfen Yönetici hesabıyla tekrar giriş yapın.';
    }
    if (response.statusCode == 403) {
      return 'Bu işlem için Yönetici yetkisi gereklidir (403).';
    }

    try {
      final metin = utf8.decode(response.bodyBytes);
      if (metin.trim().isNotEmpty) {
        final govde = jsonDecode(metin);
        if (govde is Map<String, dynamic>) {
          if (govde['mesaj'] != null) {
            return govde['mesaj'].toString();
          }
          if (govde['errors'] is Map<String, dynamic>) {
            final errors = govde['errors'] as Map<String, dynamic>;
            final mesajlar = <String>[];
            for (final deger in errors.values) {
              if (deger is List) {
                mesajlar.addAll(deger.map((e) => e.toString()));
              }
            }
            if (mesajlar.isNotEmpty) {
              return mesajlar.join('\n');
            }
          }
          if (govde['title'] != null) {
            return govde['title'].toString();
          }
        }
      }
    } catch (_) {
      // JSON çözülemezse varsayılan HTTP hata kodunu döndür
    }

    return 'Sunucu hatası (HTTP ${response.statusCode})';
  }

  /// Ortak GET yardımcı metodu: hata kodlarını tek yerde ele alır.
  Future<dynamic> _get(String yol, {bool yetkili = false}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$yol');
    final response = await _client
        .get(
          uri,
          headers: yetkili ? AuthService.instance.yetkiBasliklari : null,
        )
        .timeout(_zamanAsimi);
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception(_hataMesajiniCoz(response));
  }

  /// Ortak yetkili POST yardımcı metodu (JWT Bearer ile).
  Future<dynamic> _postAuth(String yol, Map<String, dynamic> govde) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$yol');
    final response = await _client
        .post(
          uri,
          headers: AuthService.instance.yetkiBasliklari,
          body: jsonEncode(govde),
        )
        .timeout(_zamanAsimi);

    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception(_hataMesajiniCoz(response));
  }

  /// Ortak yetkili PUT yardımcı metodu (JWT Bearer ile).
  Future<void> _putAuth(String yol, Map<String, dynamic> govde) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$yol');
    final response = await _client
        .put(
          uri,
          headers: AuthService.instance.yetkiBasliklari,
          body: jsonEncode(govde),
        )
        .timeout(_zamanAsimi);

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }
    throw Exception(_hataMesajiniCoz(response));
  }

  /// Ortak yetkili DELETE yardımcı metodu (JWT Bearer ile).
  Future<void> _deleteAuth(String yol) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$yol');
    final response = await _client
        .delete(
          uri,
          headers: AuthService.instance.yetkiBasliklari,
        )
        .timeout(_zamanAsimi);

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }
    throw Exception(_hataMesajiniCoz(response));
  }

  String _tarihIso(DateTime tarih) {
    return '${tarih.year.toString().padLeft(4, '0')}-'
        '${tarih.month.toString().padLeft(2, '0')}-'
        '${tarih.day.toString().padLeft(2, '0')}';
  }

  // ------------------------------------------------------------------ Kategoriler (CRUD)

  /// GET /api/kategoriler
  Future<List<Kategori>> getKategoriler() async {
    final data = await _get('/kategoriler') as List<dynamic>;
    return data.map((e) => Kategori.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /api/kategoriler (Yönetici)
  Future<Kategori> createKategori({required String ad, required int sira}) async {
    final data = await _postAuth('/kategoriler', {
      'ad': ad.trim(),
      'sira': sira,
    }) as Map<String, dynamic>;
    return Kategori.fromJson(data);
  }

  /// PUT /api/kategoriler/{id} (Yönetici)
  Future<void> updateKategori({
    required int id,
    required String ad,
    required int sira,
  }) async {
    await _putAuth('/kategoriler/$id', {
      'ad': ad.trim(),
      'sira': sira,
    });
  }

  /// DELETE /api/kategoriler/{id} (Yönetici)
  Future<void> deleteKategori(int id) async {
    await _deleteAuth('/kategoriler/$id');
  }

  // ------------------------------------------------------------------ Yemekler (CRUD)

  /// GET /api/yemekler (isteğe bağlı kategori filtresi ve arama metni)
  Future<List<Yemek>> getYemekler({int? kategoriId, String? ara}) async {
    final sorguParametreleri = <String>[];
    if (kategoriId != null) {
      sorguParametreleri.add('kategoriId=$kategoriId');
    }
    if (ara != null && ara.trim().isNotEmpty) {
      sorguParametreleri.add('ara=${Uri.encodeQueryComponent(ara.trim())}');
    }
    final filtre = sorguParametreleri.isEmpty ? '' : '?${sorguParametreleri.join('&')}';
    final data = await _get('/yemekler$filtre') as List<dynamic>;
    return data.map((e) => Yemek.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /api/yemekler (Yönetici)
  Future<Yemek> createYemek({
    required String ad,
    required int kategoriId,
    int? kalori,
  }) async {
    final data = await _postAuth('/yemekler', {
      'ad': ad.trim(),
      'kategoriId': kategoriId,
      'kalori': kalori,
    }) as Map<String, dynamic>;
    return Yemek.fromJson(data);
  }

  /// PUT /api/yemekler/{id} (Yönetici)
  Future<void> updateYemek({
    required int id,
    required String ad,
    required int kategoriId,
    int? kalori,
  }) async {
    await _putAuth('/yemekler/$id', {
      'ad': ad.trim(),
      'kategoriId': kategoriId,
      'kalori': kalori,
    });
  }

  /// DELETE /api/yemekler/{id} (Yönetici)
  Future<void> deleteYemek(int id) async {
    await _deleteAuth('/yemekler/$id');
  }

  // ------------------------------------------------------------------ Menüler (CRUD)

  /// GET /api/menuler/bugun?ogun=1&tarih=YYYY-MM-DD
  /// Seçili tarihin ve öğünün menüsünü Menu modeli olarak döndürür.
  Future<Menu> getGunlukMenu({DateTime? tarih, int ogun = 1}) async {
    var sorgu = '/menuler/bugun?ogun=$ogun';
    if (tarih != null) {
      sorgu += '&tarih=${_tarihIso(tarih)}';
    }
    final data = await _get(sorgu) as Map<String, dynamic>;
    return Menu.fromJson(data);
  }

  /// GET /api/menuler?yil=2026&ay=11&ogun=1 (ogun verilmezse tüm öğünler döner)
  Future<List<Menu>> getAylikMenuler({
    required int yil,
    required int ay,
    int? ogun,
  }) async {
    final ogunParam = ogun != null ? '&ogun=$ogun' : '';
    final data = await _get('/menuler?yil=$yil&ay=$ay$ogunParam') as List<dynamic>;
    return data.map((e) => Menu.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /api/menuler (Yönetici)
  Future<Menu> createMenu({
    required DateTime tarih,
    required OgunTuru ogun,
    required bool tatilMi,
    String? aciklama,
    required List<int> yemekIdleri,
  }) async {
    final data = await _postAuth('/menuler', {
      'tarih': _tarihIso(tarih),
      'ogun': ogun.deger,
      'tatilMi': tatilMi,
      'aciklama': tatilMi ? aciklama?.trim() : (aciklama?.trim().isEmpty ?? true ? null : aciklama?.trim()),
      'yemekIdleri': tatilMi ? <int>[] : yemekIdleri,
    }) as Map<String, dynamic>;
    return Menu.fromJson(data);
  }

  /// PUT /api/menuler/{id} (Yönetici)
  Future<void> updateMenu({
    required int id,
    required DateTime tarih,
    required OgunTuru ogun,
    required bool tatilMi,
    String? aciklama,
    required List<int> yemekIdleri,
  }) async {
    await _putAuth('/menuler/$id', {
      'tarih': _tarihIso(tarih),
      'ogun': ogun.deger,
      'tatilMi': tatilMi,
      'aciklama': tatilMi ? aciklama?.trim() : (aciklama?.trim().isEmpty ?? true ? null : aciklama?.trim()),
      'yemekIdleri': tatilMi ? <int>[] : yemekIdleri,
    });
  }

  /// DELETE /api/menuler/{id} (Yönetici)
  Future<void> deleteMenu(int id) async {
    await _deleteAuth('/menuler/$id');
  }

  // ------------------------------------------------------------------ Excel Menü Yükleme (5. Hafta)

  /// POST /api/menuler/excel-yukle (Yalnızca Yönetici – multipart/form-data + JWT Bearer)
  Future<ExcelYuklemeSonuc> uploadExcelMenu({
    required List<int> dosyaBaytlari,
    required String dosyaAdi,
    OgunTuru? ogun,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/menuler/excel-yukle');
    final istek = http.MultipartRequest('POST', uri);

    final token = AuthService.instance.jwtToken;
    if (token != null && token.isNotEmpty) {
      istek.headers['Authorization'] = 'Bearer $token';
    }

    if (ogun != null) {
      istek.fields['ogun'] = ogun.deger.toString();
    }

    istek.files.add(
      http.MultipartFile.fromBytes(
        'dosya',
        dosyaBaytlari,
        filename: dosyaAdi,
      ),
    );

    final akisYanit = await _client.send(istek).timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(akisYanit);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return ExcelYuklemeSonuc.fromJson(data);
    }

    throw Exception(_hataMesajiniCoz(response));
  }

  /// GET /api/menuler/excel-yuklemeleri (Yalnızca Yönetici – JWT Bearer)
  Future<List<MenuYuklemeKaydi>> getExcelYuklemeleri({int limit = 50}) async {
    final data = await _get('/menuler/excel-yuklemeleri?limit=$limit', yetkili: true) as List<dynamic>;
    return data.map((e) => MenuYuklemeKaydi.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /api/menuler/bugun?ogun=1 (1: Öğle, 2: Akşam, 3: Vejetaryen)
  Future<Map<String, dynamic>> getBugununMenusu({int ogun = 1}) async {
    return await _get('/menuler/bugun?ogun=$ogun') as Map<String, dynamic>;
  }

  /// GET /api/bot/adim?secenek=bugun_ogle&tarih=YYYY-MM-DD&ogun=1
  /// Seçenek / buton tabanlı etkileşimli sohbet botu adım yanıtını döndürür (7. Hafta).
  Future<BotAdimYanit> getBotAdimYanit({
    String secenek = 'bugun_ogle',
    DateTime? tarih,
    int? ogun,
  }) async {
    final sorgu = <String>['secenek=${Uri.encodeQueryComponent(secenek)}'];
    if (tarih != null) {
      sorgu.add('tarih=${_tarihIso(tarih)}');
    }
    if (ogun != null) {
      sorgu.add('ogun=$ogun');
    }
    final data = await _get('/bot/adim?${sorgu.join('&')}') as Map<String, dynamic>;
    return BotAdimYanit.fromJson(data);
  }

  /// GET /api/bot/adim (ham JSON uyumluluğu)
  Future<Map<String, dynamic>> getBotAdim({String secenek = 'bugun_ogle'}) async {
    return await _get('/bot/adim?secenek=$secenek') as Map<String, dynamic>;
  }

  // ------------------------------------------------------------------ Değerlendirmeler (6. Hafta)

  /// GET /api/degerlendirmeler/yemek/{yemekId}
  /// Seçilen yemeğe ait onaylanmış öğrenci yorum ve puanlarını listeler.
  Future<List<Degerlendirme>> getYemekDegerlendirmeleri(int yemekId) async {
    final data = await _get('/degerlendirmeler/yemek/$yemekId') as List<dynamic>;
    return data
        .map((e) => Degerlendirme.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/degerlendirmeler (Giriş yapmış kullanıcı – JWT Bearer)
  /// Öğrencinin bir menüdeki yemeğe 1–5 arası puan ve isteğe bağlı yorum eklemesini sağlar.
  Future<Degerlendirme> createDegerlendirme({
    required int menuId,
    required int yemekId,
    required int puan,
    String? yorum,
  }) async {
    final temizYorum = yorum?.trim();
    final data = await _postAuth('/degerlendirmeler', {
      'menuId': menuId,
      'yemekId': yemekId,
      'puan': puan,
      'yorum': (temizYorum == null || temizYorum.isEmpty) ? null : temizYorum,
    }) as Map<String, dynamic>;
    return Degerlendirme.fromJson(data);
  }

  /// GET /api/degerlendirmeler/istatistikler
  /// En beğenilen ve en az beğenilen yemekleri getirir.
  /// Uç nokta henüz API'de yayında değilse /api/yemekler verisinden hesaplanan yedek listeyi döndürür.
  Future<PopulerYemeklerYanit> getPopulerYemekler() async {
    try {
      final data = await _get('/degerlendirmeler/istatistikler') as Map<String, dynamic>;
      return PopulerYemeklerYanit.fromJson(data);
    } catch (_) {
      final yemekler = await getYemekler();
      final puanlilar = yemekler.where((y) => y.ortalamaPuan != null).toList();
      final kaynak = puanlilar.isNotEmpty ? puanlilar : yemekler;

      final istatistikler = kaynak
          .map(
            (y) => YemekPuanIstatistik(
              yemekId: y.id,
              yemekAdi: y.ad,
              kategoriId: y.kategoriId,
              kategoriAdi: y.kategoriAdi,
              kalori: y.kalori,
              ortalamaPuan: y.ortalamaPuan ?? 0.0,
              degerlendirmeSayisi: y.ortalamaPuan != null ? 1 : 0,
            ),
          )
          .toList();

      final enIyi = [...istatistikler]
        ..sort((a, b) => b.ortalamaPuan.compareTo(a.ortalamaPuan));
      final enAz = [...istatistikler]
        ..sort((a, b) => a.ortalamaPuan.compareTo(b.ortalamaPuan));

      return PopulerYemeklerYanit(
        enBegenilenler: enIyi.take(10).toList(),
        enAzBegenilenler: enAz.take(10).toList(),
      );
    }
  }

  /// GET /api/degerlendirmeler/moderasyon (Yalnızca Yönetici – JWT Bearer)
  /// Yönetici moderasyonu için tüm değerlendirmeleri (isteğe bağlı onay filtresiyle) listeler.
  Future<List<Degerlendirme>> getModerasyonDegerlendirmeleri({bool? onaylandi}) async {
    final filtre = onaylandi != null ? '?onaylandi=$onaylandi' : '';
    final data = await _get('/degerlendirmeler/moderasyon$filtre', yetkili: true) as List<dynamic>;
    return data
        .map((e) => Degerlendirme.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// PUT /api/degerlendirmeler/{id}/onay (Yalnızca Yönetici – JWT Bearer)
  /// Öğrenci yorumunu onaylar veya onayını kaldırır.
  Future<void> updateDegerlendirmeOnay({
    required int id,
    required bool onaylandi,
  }) async {
    await _putAuth('/degerlendirmeler/$id/onay', {
      'onaylandi': onaylandi,
    });
  }

  /// DELETE /api/degerlendirmeler/{id} (Yalnızca Yönetici – JWT Bearer)
  /// Uygunsuz öğrenci yorumunu kalıcı olarak siler.
  Future<void> deleteDegerlendirme(int id) async {
    await _deleteAuth('/degerlendirmeler/$id');
  }

  /// GET /api/degerlendirmeler/yonetim-ozeti (Yalnızca Yönetici – JWT Bearer)
  /// Yönetici panelindeki fl_chart puan ve memnuniyet grafikleri için özet verileri döndürür (8. Hafta).
  Future<YonetimIstatistikOzeti> getYonetimIstatistikOzeti() async {
    final data = await _get('/degerlendirmeler/yonetim-ozeti', yetkili: true)
        as Map<String, dynamic>;
    return YonetimIstatistikOzeti.fromJson(data);
  }
}
