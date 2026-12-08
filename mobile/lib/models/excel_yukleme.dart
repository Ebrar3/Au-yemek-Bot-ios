import 'menu.dart';

/// POST /api/menuler/excel-yukle yanıt modeli (5. Hafta Görevi).
class ExcelYuklemeSonuc {
  final int menuYuklemeId;
  final String dosyaAdi;
  final OgunTuru ogun;
  final String ogunAdi;
  final int yil;
  final int ay;
  final int eklenenMenu;
  final int guncellenenMenu;
  final int tatilGunu;
  final int yeniYemek;
  final List<String> uyarilar;

  const ExcelYuklemeSonuc({
    required this.menuYuklemeId,
    required this.dosyaAdi,
    required this.ogun,
    required this.ogunAdi,
    required this.yil,
    required this.ay,
    required this.eklenenMenu,
    required this.guncellenenMenu,
    required this.tatilGunu,
    required this.yeniYemek,
    required this.uyarilar,
  });

  factory ExcelYuklemeSonuc.fromJson(Map<String, dynamic> json) {
    final ogun = OgunTuru.fromValue(json['ogun']);
    final hamUyarilar = (json['uyarilar'] as List<dynamic>?) ?? const [];
    return ExcelYuklemeSonuc(
      menuYuklemeId: json['menuYuklemeId'] as int? ?? 0,
      dosyaAdi: (json['dosyaAdi'] ?? '').toString(),
      ogun: ogun,
      ogunAdi: (json['ogunAdi'] ?? ogun.etiket).toString(),
      yil: json['yil'] as int? ?? 0,
      ay: json['ay'] as int? ?? 0,
      eklenenMenu: json['eklenenMenu'] as int? ?? 0,
      guncellenenMenu: json['guncellenenMenu'] as int? ?? 0,
      tatilGunu: json['tatilGunu'] as int? ?? 0,
      yeniYemek: json['yeniYemek'] as int? ?? 0,
      uyarilar: hamUyarilar.map((e) => e.toString()).toList(),
    );
  }
}

/// GET /api/menuler/excel-yuklemeleri geçmiş kayıt modeli (MenuYuklemeleri tablosu).
class MenuYuklemeKaydi {
  final int id;
  final String dosyaAdi;
  final int yil;
  final int ay;
  final OgunTuru ogun;
  final String ogunAdi;
  final String? yukleyenKullaniciId;
  final String yukleyenKullaniciAdi;
  final DateTime yuklemeTarihi;
  final int eklenenMenuSayisi;
  final int guncellenenMenuSayisi;
  final int tatilGunuSayisi;
  final int yeniYemekSayisi;
  final List<String> uyarilar;

  const MenuYuklemeKaydi({
    required this.id,
    required this.dosyaAdi,
    required this.yil,
    required this.ay,
    required this.ogun,
    required this.ogunAdi,
    this.yukleyenKullaniciId,
    required this.yukleyenKullaniciAdi,
    required this.yuklemeTarihi,
    required this.eklenenMenuSayisi,
    required this.guncellenenMenuSayisi,
    required this.tatilGunuSayisi,
    required this.yeniYemekSayisi,
    required this.uyarilar,
  });

  factory MenuYuklemeKaydi.fromJson(Map<String, dynamic> json) {
    final ogun = OgunTuru.fromValue(json['ogun']);
    final hamUyarilar = (json['uyarilar'] as List<dynamic>?) ?? const [];
    final tarihStr = json['yuklemeTarihi']?.toString() ?? '';

    return MenuYuklemeKaydi(
      id: json['id'] as int? ?? 0,
      dosyaAdi: (json['dosyaAdi'] ?? '').toString(),
      yil: json['yil'] as int? ?? 0,
      ay: json['ay'] as int? ?? 0,
      ogun: ogun,
      ogunAdi: (json['ogunAdi'] ?? ogun.etiket).toString(),
      yukleyenKullaniciId: json['yukleyenKullaniciId']?.toString(),
      yukleyenKullaniciAdi: (json['yukleyenKullaniciAdi'] ?? 'Sistem').toString(),
      yuklemeTarihi: DateTime.tryParse(tarihStr) ?? DateTime.now(),
      eklenenMenuSayisi: json['eklenenMenuSayisi'] as int? ?? 0,
      guncellenenMenuSayisi: json['guncellenenMenuSayisi'] as int? ?? 0,
      tatilGunuSayisi: json['tatilGunuSayisi'] as int? ?? 0,
      yeniYemekSayisi: json['yeniYemekSayisi'] as int? ?? 0,
      uyarilar: hamUyarilar.map((e) => e.toString()).toList(),
    );
  }
}
