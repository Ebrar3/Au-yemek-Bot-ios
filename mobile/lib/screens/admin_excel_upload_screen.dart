import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/excel_yukleme.dart';
import '../models/menu.dart';
import '../services/api_service.dart';

/// Yalnızca Yönetici rolüne açık Aylık Excel Menü Yükleme ve Geçmiş Ekranı (5. Hafta – Görev 2).
class AdminExcelUploadScreen extends StatefulWidget {
  const AdminExcelUploadScreen({super.key});

  @override
  State<AdminExcelUploadScreen> createState() => _AdminExcelUploadScreenState();
}

class _AdminExcelUploadScreenState extends State<AdminExcelUploadScreen> {
  final ApiService _api = ApiService();

  String? _seciliDosyaAdi;
  Uint8List? _seciliDosyaBaytlari;
  OgunTuru? _seciliOgun; // null => dosya başlığından otomatik algıla

  bool _yukleniyor = false;
  String? _hataMesaji;
  ExcelYuklemeSonuc? _sonSonuc;

  bool _gecmisYukleniyor = true;
  String? _gecmisHatasi;
  List<MenuYuklemeKaydi> _gecmis = [];

  static const _ayAdlari = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  @override
  void initState() {
    super.initState();
    _gecmisiYukle();
  }

  Future<void> _gecmisiYukle() async {
    setState(() {
      _gecmisYukleniyor = true;
      _gecmisHatasi = null;
    });

    try {
      final liste = await _api.getExcelYuklemeleri();
      if (!mounted) return;
      setState(() => _gecmis = liste);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gecmisHatasi = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _gecmisYukleniyor = false);
      }
    }
  }

  Future<void> _dosyaSec() async {
    setState(() => _hataMesaji = null);

    try {
      final secilen = await FilePicker.pickFile(
        dialogTitle: 'Aylık Yemekhane Excel Dosyası Seç (.xlsx)',
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );

      if (secilen == null) return;

      if (!secilen.name.toLowerCase().endsWith('.xlsx')) {
        setState(() {
          _hataMesaji = 'Lütfen yalnızca .xlsx uzantılı bir Excel dosyası seçiniz.';
        });
        return;
      }

      final baytlar = await secilen.readAsBytes();
      if (!mounted) return;

      if (baytlar.isEmpty) {
        setState(() {
          _hataMesaji = 'Seçilen Excel dosyası boş görünüyor.';
        });
        return;
      }

      setState(() {
        _seciliDosyaAdi = secilen.name;
        _seciliDosyaBaytlari = baytlar;
        _sonSonuc = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hataMesaji = 'Dosya seçilirken hata oluştu: $e';
      });
    }
  }

  Future<void> _excelYukle() async {
    if (_seciliDosyaBaytlari == null || _seciliDosyaAdi == null) {
      setState(() {
        _hataMesaji = 'Önce bir .xlsx Excel menü dosyası seçiniz.';
      });
      return;
    }

    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
    });

    try {
      final sonuc = await _api.uploadExcelMenu(
        dosyaBaytlari: _seciliDosyaBaytlari!,
        dosyaAdi: _seciliDosyaAdi!,
        ogun: _seciliOgun,
      );

      if (!mounted) return;
      setState(() {
        _sonSonuc = sonuc;
        _seciliDosyaAdi = null;
        _seciliDosyaBaytlari = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${sonuc.dosyaAdi} aktarıldı (${sonuc.eklenenMenu} eklendi, ${sonuc.guncellenenMenu} güncellendi).',
          ),
        ),
      );

      await _gecmisiYukle();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hataMesaji = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _yukleniyor = false);
      }
    }
  }

  String _ayYilMetni(int ay, int yil) {
    if (ay >= 1 && ay <= 12) {
      return '${_ayAdlari[ay - 1]} $yil';
    }
    return '$ay/$yil';
  }

  String _tarihSaatBicimlendir(DateTime t) {
    final yerel = t.toLocal();
    return '${yerel.day.toString().padLeft(2, '0')}.'
        '${yerel.month.toString().padLeft(2, '0')}.'
        '${yerel.year} '
        '${yerel.hour.toString().padLeft(2, '0')}:'
        '${yerel.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aylık Excel Menü Yükleme'),
        actions: [
          IconButton(
            tooltip: 'Geçmişi Yenile',
            onPressed: _gecmisiYukle,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _gecmisiYukle,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1) Excel Dosya Seçim ve Yükleme Kartı
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.upload_file,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Yeni Aylık Excel Dosyası Yükle',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ankara Üniversitesi aylık Öğle, Akşam veya Vejetaryen (.xlsx) menü listesini seçin. '
                      'Hatalı tarih, eksik sütun ve kalori toplamları otomatik kontrol edilip uyarı olarak raporlanır.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<OgunTuru?>(
                      initialValue: _seciliOgun,
                      decoration: const InputDecoration(
                        labelText: 'Öğün Türü',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.restaurant),
                      ),
                      items: const [
                        DropdownMenuItem<OgunTuru?>(
                          value: null,
                          child: Text('Otomatik Algıla (Excel Başlığından)'),
                        ),
                        DropdownMenuItem<OgunTuru?>(
                          value: OgunTuru.ogle,
                          child: Text('☀️ Öğle Yemeği'),
                        ),
                        DropdownMenuItem<OgunTuru?>(
                          value: OgunTuru.aksam,
                          child: Text('🌙 Akşam Yemeği'),
                        ),
                        DropdownMenuItem<OgunTuru?>(
                          value: OgunTuru.vejetaryen,
                          child: Text('🥗 Vejetaryen Menüsü'),
                        ),
                      ],
                      onChanged: _yukleniyor
                          ? null
                          : (val) => setState(() => _seciliOgun = val),
                    ),
                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: _yukleniyor ? null : _dosyaSec,
                      icon: const Icon(Icons.folder_open),
                      label: Text(
                        _seciliDosyaAdi == null
                            ? '.xlsx Excel Dosyası Seç'
                            : 'Dosyayı Değiştir',
                      ),
                    ),

                    if (_seciliDosyaAdi != null && _seciliDosyaBaytlari != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.description_outlined),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _seciliDosyaAdi!,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '${(_seciliDosyaBaytlari!.length / 1024).toStringAsFixed(1)} KB',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Seçimi Kaldır',
                              onPressed: _yukleniyor
                                  ? null
                                  : () => setState(() {
                                        _seciliDosyaAdi = null;
                                        _seciliDosyaBaytlari = null;
                                      }),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (_hataMesaji != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Theme.of(context).colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _hataMesaji!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: (_yukleniyor || _seciliDosyaBaytlari == null)
                          ? null
                          : _excelYukle,
                      icon: _yukleniyor
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload),
                      label: Text(_yukleniyor ? 'Aktarılıyor...' : 'Excel Menüsünü İçe Aktar'),
                    ),
                  ],
                ),
              ),
            ),

            // 2) Son Yükleme Sonucu ve Hatalı Tarih / Kalori Uyarıları
            if (_sonSonuc != null) ...[
              const SizedBox(height: 16),
              _SonucOzetiKarti(
                sonuc: _sonSonuc!,
                donemMetni: _ayYilMetni(_sonSonuc!.ay, _sonSonuc!.yil),
              ),
            ],

            // 3) MenuYuklemeleri Veritabanı Geçmişi
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Geçmiş Excel Yüklemeleri',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  '${_gecmis.length} kayıt',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_gecmisYukleniyor)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_gecmisHatasi != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(_gecmisHatasi!, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _gecmisiYukle,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tekrar Dene'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_gecmis.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Henüz kayıtlı bir Excel menü yüklemesi bulunmuyor.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._gecmis.map(
                (kayit) => Card(
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: kayit.uyarilar.isNotEmpty
                          ? Colors.orange.shade100
                          : Colors.green.shade100,
                      child: Icon(
                        kayit.uyarilar.isNotEmpty
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        color: kayit.uyarilar.isNotEmpty
                            ? Colors.deepOrange
                            : Colors.green.shade800,
                      ),
                    ),
                    title: Text(
                      kayit.dosyaAdi,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${_ayYilMetni(kayit.ay, kayit.yil)} • ${kayit.ogunAdi}\n'
                      '${kayit.yukleyenKullaniciAdi} • ${_tarihSaatBicimlendir(kayit.yuklemeTarihi)}',
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(
                            label: Text('Eklenen: ${kayit.eklenenMenuSayisi}'),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text('Güncellenen: ${kayit.guncellenenMenuSayisi}'),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text('Tatil: ${kayit.tatilGunuSayisi}'),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text('Yeni Yemek: ${kayit.yeniYemekSayisi}'),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      if (kayit.uyarilar.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amber.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tespit Edilen Uyarılar (${kayit.uyarilar.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ...kayit.uyarilar.map(
                                (u) => Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text('• $u', style: const TextStyle(fontSize: 12)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SonucOzetiKarti extends StatelessWidget {
  final ExcelYuklemeSonuc sonuc;
  final String donemMetni;

  const _SonucOzetiKarti({
    required this.sonuc,
    required this.donemMetni,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aktarım Tamamlandı (Kayıt #${sonuc.menuYuklemeId})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade900,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('${sonuc.dosyaAdi} • $donemMetni (${sonuc.ogunAdi})'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(label: Text('Eklenen Menü: ${sonuc.eklenenMenu}')),
                Chip(label: Text('Güncellenen: ${sonuc.guncellenenMenu}')),
                Chip(label: Text('Tatil Günü: ${sonuc.tatilGunu}')),
                Chip(label: Text('Yeni Yemek: ${sonuc.yeniYemek}')),
              ],
            ),
            if (sonuc.uyarilar.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Colors.deepOrange, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          'Hatalı Tarih / Kalori Uyarıları (${sonuc.uyarilar.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...sonuc.uyarilar.map(
                      (u) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('• $u'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
