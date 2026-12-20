/// Öğrenci yemek puanlama ve yorum kaydı modeli (6. Hafta).
class Degerlendirme {
  final int id;
  final String? kullaniciId;
  final String kullaniciAdi;
  final int menuId;
  final int yemekId;
  final String yemekAdi;
  final int puan;
  final String? yorum;
  final DateTime tarih;
  final bool onaylandi;

  const Degerlendirme({
    required this.id,
    this.kullaniciId,
    this.kullaniciAdi = 'Öğrenci',
    required this.menuId,
    required this.yemekId,
    this.yemekAdi = '',
    required this.puan,
    this.yorum,
    required this.tarih,
    this.onaylandi = true,
  });

  factory Degerlendirme.fromJson(Map<String, dynamic> json) {
    final tarihHam = json['tarih']?.toString() ?? '';
    return Degerlendirme(
      id: json['id'] as int? ?? 0,
      kullaniciId: json['kullaniciId']?.toString(),
      kullaniciAdi: (json['kullaniciAdi'] ?? json['adSoyad'] ?? 'Öğrenci').toString(),
      menuId: json['menuId'] as int? ?? 0,
      yemekId: json['yemekId'] as int? ?? 0,
      yemekAdi: (json['yemekAdi'] ?? '').toString(),
      puan: json['puan'] as int? ?? 0,
      yorum: json['yorum'] as String?,
      tarih: DateTime.tryParse(tarihHam) ?? DateTime.now(),
      onaylandi: json['onaylandi'] as bool? ?? true,
    );
  }
}

/// En beğenilen / en az beğenilen yemekler ekranı için puan istatistik modeli (6. Hafta).
class YemekPuanIstatistik {
  final int yemekId;
  final String yemekAdi;
  final int? kategoriId;
  final String kategoriAdi;
  final int? kalori;
  final double ortalamaPuan;
  final int degerlendirmeSayisi;

  const YemekPuanIstatistik({
    required this.yemekId,
    required this.yemekAdi,
    this.kategoriId,
    required this.kategoriAdi,
    this.kalori,
    required this.ortalamaPuan,
    required this.degerlendirmeSayisi,
  });

  factory YemekPuanIstatistik.fromJson(Map<String, dynamic> json) {
    return YemekPuanIstatistik(
      yemekId: (json['yemekId'] ?? json['id'] ?? 0) as int,
      yemekAdi: (json['yemekAdi'] ?? json['ad'] ?? '').toString(),
      kategoriId: json['kategoriId'] as int?,
      kategoriAdi: (json['kategoriAdi'] ?? '').toString(),
      kalori: json['kalori'] as int?,
      ortalamaPuan: (json['ortalamaPuan'] as num?)?.toDouble() ?? 0.0,
      degerlendirmeSayisi: (json['degerlendirmeSayisi'] ?? json['puanSayisi'] ?? 0) as int,
    );
  }
}

/// /api/degerlendirmeler/istatistikler yanıt modeli.
class PopulerYemeklerYanit {
  final List<YemekPuanIstatistik> enBegenilenler;
  final List<YemekPuanIstatistik> enAzBegenilenler;

  const PopulerYemeklerYanit({
    required this.enBegenilenler,
    required this.enAzBegenilenler,
  });

  factory PopulerYemeklerYanit.fromJson(Map<String, dynamic> json) {
    final enIyiHam = (json['enBegenilenler'] as List<dynamic>?) ?? const [];
    final enAzHam = (json['enAzBegenilenler'] as List<dynamic>?) ?? const [];

    return PopulerYemeklerYanit(
      enBegenilenler: enIyiHam
          .map((e) => YemekPuanIstatistik.fromJson(e as Map<String, dynamic>))
          .toList(),
      enAzBegenilenler: enAzHam
          .map((e) => YemekPuanIstatistik.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// 1–5 yıldız puan dağılımı kalemi (8. Hafta – fl_chart PieChart).
class PuanDagilimItem {
  final int puan;
  final int adet;

  const PuanDagilimItem({required this.puan, required this.adet});

  factory PuanDagilimItem.fromJson(Map<String, dynamic> json) {
    return PuanDagilimItem(
      puan: json['puan'] as int? ?? 0,
      adet: json['adet'] as int? ?? 0,
    );
  }
}

/// Kategori bazlı memnuniyet ortalaması (8. Hafta – fl_chart BarChart).
class KategoriPuanItem {
  final int kategoriId;
  final String kategoriAdi;
  final double ortalamaPuan;
  final int degerlendirmeSayisi;

  const KategoriPuanItem({
    required this.kategoriId,
    required this.kategoriAdi,
    required this.ortalamaPuan,
    required this.degerlendirmeSayisi,
  });

  factory KategoriPuanItem.fromJson(Map<String, dynamic> json) {
    return KategoriPuanItem(
      kategoriId: json['kategoriId'] as int? ?? 0,
      kategoriAdi: (json['kategoriAdi'] ?? '').toString(),
      ortalamaPuan: (json['ortalamaPuan'] as num?)?.toDouble() ?? 0.0,
      degerlendirmeSayisi: json['degerlendirmeSayisi'] as int? ?? 0,
    );
  }
}

/// Günlük ortalama memnuniyet trendi noktası (8. Hafta – fl_chart LineChart).
class GunlukPuanTrendItem {
  final DateTime tarih;
  final double ortalamaPuan;
  final int adet;

  const GunlukPuanTrendItem({
    required this.tarih,
    required this.ortalamaPuan,
    required this.adet,
  });

  factory GunlukPuanTrendItem.fromJson(Map<String, dynamic> json) {
    return GunlukPuanTrendItem(
      tarih: DateTime.tryParse(json['tarih']?.toString() ?? '') ?? DateTime.now(),
      ortalamaPuan: (json['ortalamaPuan'] as num?)?.toDouble() ?? 0.0,
      adet: json['adet'] as int? ?? 0,
    );
  }
}

/// GET /api/degerlendirmeler/yonetim-ozeti yanıt modeli (8. Hafta).
class YonetimIstatistikOzeti {
  final int toplamDegerlendirme;
  final int onayliSayisi;
  final int bekleyenSayisi;
  final double genelOrtalamaPuan;
  final int degerlendirilenYemekSayisi;
  final List<PuanDagilimItem> puanDagilimi;
  final List<KategoriPuanItem> kategoriOrtalamalari;
  final List<GunlukPuanTrendItem> gunlukTrend;
  final List<YemekPuanIstatistik> enBegenilenler;
  final List<YemekPuanIstatistik> enAzBegenilenler;

  const YonetimIstatistikOzeti({
    required this.toplamDegerlendirme,
    required this.onayliSayisi,
    required this.bekleyenSayisi,
    required this.genelOrtalamaPuan,
    required this.degerlendirilenYemekSayisi,
    required this.puanDagilimi,
    required this.kategoriOrtalamalari,
    required this.gunlukTrend,
    required this.enBegenilenler,
    required this.enAzBegenilenler,
  });

  factory YonetimIstatistikOzeti.fromJson(Map<String, dynamic> json) {
    return YonetimIstatistikOzeti(
      toplamDegerlendirme: json['toplamDegerlendirme'] as int? ?? 0,
      onayliSayisi: json['onayliSayisi'] as int? ?? 0,
      bekleyenSayisi: json['bekleyenSayisi'] as int? ?? 0,
      genelOrtalamaPuan: (json['genelOrtalamaPuan'] as num?)?.toDouble() ?? 0.0,
      degerlendirilenYemekSayisi: json['degerlendirilenYemekSayisi'] as int? ?? 0,
      puanDagilimi: ((json['puanDagilimi'] as List<dynamic>?) ?? const [])
          .map((e) => PuanDagilimItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      kategoriOrtalamalari: ((json['kategoriOrtalamalari'] as List<dynamic>?) ?? const [])
          .map((e) => KategoriPuanItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      gunlukTrend: ((json['gunlukTrend'] as List<dynamic>?) ?? const [])
          .map((e) => GunlukPuanTrendItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      enBegenilenler: ((json['enBegenilenler'] as List<dynamic>?) ?? const [])
          .map((e) => YemekPuanIstatistik.fromJson(e as Map<String, dynamic>))
          .toList(),
      enAzBegenilenler: ((json['enAzBegenilenler'] as List<dynamic>?) ?? const [])
          .map((e) => YemekPuanIstatistik.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
