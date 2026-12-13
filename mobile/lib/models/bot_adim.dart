import 'menu.dart';
import 'yemek.dart';

/// Etkileşimli sohbet botundaki tıklanabilir seçenek butonu modeli (7. Hafta Görevi).
/// Web API'deki `BotSecenekButonuDto` ile birebir uyumludur.
class BotSecenekButonu {
  final String kod;
  final String etiket;
  final DateTime? hedefTarih;
  final OgunTuru? hedefOgun;

  const BotSecenekButonu({
    required this.kod,
    required this.etiket,
    this.hedefTarih,
    this.hedefOgun,
  });

  factory BotSecenekButonu.fromJson(Map<String, dynamic> json) {
    final tarihStr = json['hedefTarih']?.toString();
    final hedefOgunHam = json['hedefOgun'];

    return BotSecenekButonu(
      kod: (json['kod'] ?? '').toString(),
      etiket: (json['etiket'] ?? '').toString(),
      hedefTarih: (tarihStr != null && tarihStr.isNotEmpty)
          ? DateTime.tryParse(tarihStr)
          : null,
      hedefOgun: hedefOgunHam != null ? OgunTuru.fromValue(hedefOgunHam) : null,
    );
  }
}

/// `GET /api/bot/adim` uç noktasından dönen zenginleştirilmiş sohbet botu yanıt modeli (7. Hafta Görevi).
/// Web API'deki `BotAdimYanitDto` ile birebir uyumludur.
class BotAdimYanit {
  final String secenek;
  final String baslik;
  final String mesaj;
  final DateTime tarih;
  final DateTime baslangicTarihi;
  final OgunTuru ogun;
  final String ogunAdi;
  final int? menuId;
  final int? toplamKalori;
  final bool tatilMi;
  final String? aciklama;
  final bool puanlamaModuMu;
  final String? destekEposta;
  final List<Yemek> yemekler;
  final List<BotSecenekButonu> secenekButonlari;

  const BotAdimYanit({
    required this.secenek,
    required this.baslik,
    required this.mesaj,
    required this.tarih,
    required this.baslangicTarihi,
    required this.ogun,
    required this.ogunAdi,
    this.menuId,
    this.toplamKalori,
    this.tatilMi = false,
    this.aciklama,
    this.puanlamaModuMu = false,
    this.destekEposta,
    this.yemekler = const [],
    this.secenekButonlari = const [],
  });

  factory BotAdimYanit.fromJson(Map<String, dynamic> json) {
    final simdi = DateTime.now();
    final tarihStr = json['tarih']?.toString() ?? '';
    final baslangicStr = json['baslangicTarihi']?.toString() ?? '';
    final ogun = OgunTuru.fromValue(json['ogun']);

    final hamYemekler = (json['yemekler'] as List<dynamic>?) ?? const [];
    final hamButonlar = (json['secenekButonlari'] as List<dynamic>?) ?? const [];

    return BotAdimYanit(
      secenek: (json['secenek'] ?? 'bugun_ogle').toString(),
      baslik: (json['baslik'] ?? 'Aü Bot').toString(),
      mesaj: (json['mesaj'] ?? '').toString(),
      tarih: DateTime.tryParse(tarihStr) ?? simdi,
      baslangicTarihi: DateTime.tryParse(baslangicStr) ?? simdi,
      ogun: ogun,
      ogunAdi: (json['ogunAdi'] ?? ogun.etiket).toString(),
      menuId: json['menuId'] as int?,
      toplamKalori: json['toplamKalori'] as int?,
      tatilMi: json['tatilMi'] as bool? ?? false,
      aciklama: json['aciklama'] as String?,
      puanlamaModuMu: json['puanlamaModuMu'] as bool? ?? false,
      destekEposta: json['destekEposta'] as String?,
      yemekler: hamYemekler
          .map((e) => Yemek.fromJson(e as Map<String, dynamic>))
          .toList(),
      secenekButonlari: hamButonlar
          .map((e) => BotSecenekButonu.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
