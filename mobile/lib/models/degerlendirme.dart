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
