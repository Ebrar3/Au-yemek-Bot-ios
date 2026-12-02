class Kategori {
  final int id;
  final String ad;
  final int sira;
  final int yemekSayisi;

  const Kategori({
    required this.id,
    required this.ad,
    required this.sira,
    this.yemekSayisi = 0,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) {
    return Kategori(
      id: json['id'] as int,
      ad: json['ad'] as String,
      sira: json['sira'] as int? ?? 1,
      yemekSayisi: json['yemekSayisi'] as int? ?? 0,
    );
  }
}
