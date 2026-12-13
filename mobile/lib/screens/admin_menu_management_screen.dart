import 'package:flutter/material.dart';
import '../models/menu.dart';
import '../models/yemek.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

/// Yalnızca Yönetici rolüne açık Günlük/Aylık Menü Tam CRUD ekranı (5. Hafta Görevi).
/// GET/POST/PUT/DELETE işlemlerini JWT Bearer token ile Web API üzerinden gerçekleştirir.
class AdminMenuManagementScreen extends StatefulWidget {
  const AdminMenuManagementScreen({super.key});

  @override
  State<AdminMenuManagementScreen> createState() => _AdminMenuManagementScreenState();
}

class _AdminMenuManagementScreenState extends State<AdminMenuManagementScreen> {
  final ApiService _api = ApiService();

  static const _ayAdlari = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  int _yil = DateTime.now().year;
  int _ay = DateTime.now().month; // Güncel ay (Aralık 2026) menüleriyle başlar; oklarla diğer aylara geçilebilir
  OgunTuru? _seciliOgunFiltresi; // null = tüm öğünler
  List<Menu> _menuler = [];
  bool _yukleniyor = true;
  String? _hataMesaji;

  @override
  void initState() {
    super.initState();
    _menuleriYukle();
  }

  Future<void> _menuleriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
    });

    try {
      final liste = await _api.getAylikMenuler(
        yil: _yil,
        ay: _ay,
        ogun: _seciliOgunFiltresi?.deger,
      );
      if (!mounted) return;
      setState(() => _menuler = liste);
    } catch (e) {
      if (!mounted) return;
      setState(() => _hataMesaji = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _ayDegistir(int fark) {
    final yeni = DateTime(_yil, _ay + fark, 1);
    setState(() {
      _yil = yeni.year;
      _ay = yeni.month;
    });
    _menuleriYukle();
  }

  void _bilgiGoster(String mesaj, {bool hata = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: hata ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  String _tarihBicimlendir(DateTime t) {
    return '${t.day} ${_ayAdlari[t.month - 1]} ${t.year}';
  }

  Future<void> _menuFormuAc({Menu? duzenlenecek}) async {
    final kaydedildi = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _AdminMenuFormScreen(
          duzenlenecek: duzenlenecek,
          varsayilanYil: _yil,
          varsayilanAy: _ay,
        ),
      ),
    );

    if (kaydedildi == true) {
      await _menuleriYukle();
    }
  }

  Future<void> _menuSil(Menu menu) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Menüyü Sil'),
        content: Text(
          '${_tarihBicimlendir(menu.tarih)} (${menu.ogun.etiket}) menüsünü silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (onay != true) return;

    try {
      await _api.deleteMenu(menu.id);
      _bilgiGoster('Menü silindi.');
      await _menuleriYukle();
    } catch (e) {
      _bilgiGoster(e.toString().replaceFirst('Exception: ', ''), hata: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.instance.yoneticiMi) {
      return Scaffold(
        appBar: AppBar(title: const Text('Menü Yönetimi')),
        body: const Center(
          child: Text('Bu ekran yalnızca Yönetici rolüne açıktır.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menü Yönetimi (CRUD)'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _menuleriYukle,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _menuFormuAc(),
        icon: const Icon(Icons.add),
        label: const Text('Yeni Menü'),
      ),
      body: Column(
        children: [
          // 1) Ay seçici
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Önceki Ay',
                      onPressed: () => _ayDegistir(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      '${_ayAdlari[_ay - 1]} $_yil (${_menuler.length} menü)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    IconButton(
                      tooltip: 'Sonraki Ay',
                      onPressed: () => _ayDegistir(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2) Öğün filtresi
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('Tümü'),
                    selected: _seciliOgunFiltresi == null,
                    onSelected: (_) {
                      setState(() => _seciliOgunFiltresi = null);
                      _menuleriYukle();
                    },
                  ),
                ),
                ...OgunTuru.values.map(
                  (ogun) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(ogun.etiket),
                      selected: _seciliOgunFiltresi == ogun,
                      onSelected: (_) {
                        setState(() => _seciliOgunFiltresi = ogun);
                        _menuleriYukle();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 3) Menü listesi
          Expanded(
            child: _yukleniyor
                ? const Center(child: CircularProgressIndicator())
                : _hataMesaji != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off, size: 44),
                              const SizedBox(height: 8),
                              Text(_hataMesaji!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _menuleriYukle,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Tekrar Dene'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _menuler.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.calendar_today_outlined, size: 44),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${_ayAdlari[_ay - 1]} $_yil için kayıtlı menü bulunamadı.',
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    onPressed: () => _menuFormuAc(),
                                    icon: const Icon(Icons.add),
                                    label: const Text('Bu Aya Yeni Menü Ekle'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _menuleriYukle,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                              itemCount: _menuler.length,
                              itemBuilder: (context, index) {
                                final menu = _menuler[index];
                                return Card(
                                  color: menu.tatilMi ? Colors.amber.shade50 : null,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${_tarihBicimlendir(menu.tarih)} • ${menu.ogun.etiket}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                            if (menu.tatilMi)
                                              const Chip(
                                                label: Text('Resmi Tatil'),
                                                visualDensity: VisualDensity.compact,
                                              )
                                            else if (menu.toplamKalori != null)
                                              Chip(
                                                label: Text('${menu.toplamKalori} kcal'),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                            IconButton(
                                              tooltip: 'Düzenle',
                                              icon: const Icon(Icons.edit_outlined),
                                              onPressed: () => _menuFormuAc(duzenlenecek: menu),
                                            ),
                                            IconButton(
                                              tooltip: 'Sil',
                                              icon: Icon(
                                                Icons.delete_outline,
                                                color: Theme.of(context).colorScheme.error,
                                              ),
                                              onPressed: () => _menuSil(menu),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        if (menu.tatilMi)
                                          Text(menu.aciklama ?? 'Resmi Tatil')
                                        else
                                          Text(
                                            menu.yemekler.map((y) => y.ad).join(' • '),
                                            style: Theme.of(context).textTheme.bodyMedium,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

/// Menü Ekleme (POST) ve Menü Güncelleme (PUT) tam doğrulamalı form ekranı.
class _AdminMenuFormScreen extends StatefulWidget {
  final Menu? duzenlenecek;
  final int varsayilanYil;
  final int varsayilanAy;

  const _AdminMenuFormScreen({
    this.duzenlenecek,
    required this.varsayilanYil,
    required this.varsayilanAy,
  });

  @override
  State<_AdminMenuFormScreen> createState() => _AdminMenuFormScreenState();
}

class _AdminMenuFormScreenState extends State<_AdminMenuFormScreen> {
  final ApiService _api = ApiService();
  final _formKey = GlobalKey<FormState>();
  final _aciklamaController = TextEditingController();
  final _yemekAramaController = TextEditingController();

  late DateTime _seciliTarih;
  late OgunTuru _seciliOgun;
  late bool _tatilMi;
  final List<int> _seciliYemekIdleri = [];

  List<Yemek> _tumYemekler = [];
  bool _yemeklerYukleniyor = true;
  bool _kaydediliyor = false;
  String? _hataMesaji;

  @override
  void initState() {
    super.initState();
    final mevcut = widget.duzenlenecek;
    if (mevcut != null) {
      _seciliTarih = mevcut.tarih;
      _seciliOgun = mevcut.ogun;
      _tatilMi = mevcut.tatilMi;
      _aciklamaController.text = mevcut.aciklama ?? '';
      _seciliYemekIdleri.addAll(mevcut.yemekler.map((y) => y.id));
    } else {
      final simdi = DateTime.now();
      _seciliTarih = (simdi.year == widget.varsayilanYil && simdi.month == widget.varsayilanAy)
          ? simdi
          : DateTime(widget.varsayilanYil, widget.varsayilanAy, 1);
      _seciliOgun = OgunTuru.ogle;
      _tatilMi = false;
    }
    _yemekleriYukle();
  }

  @override
  void dispose() {
    _aciklamaController.dispose();
    _yemekAramaController.dispose();
    super.dispose();
  }

  Future<void> _yemekleriYukle() async {
    try {
      final yemekler = await _api.getYemekler();
      if (!mounted) return;
      setState(() {
        _tumYemekler = yemekler;
        _yemeklerYukleniyor = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hataMesaji = e.toString().replaceFirst('Exception: ', '');
        _yemeklerYukleniyor = false;
      });
    }
  }

  Future<void> _tarihSec() async {
    final secilen = await showDatePicker(
      context: context,
      initialDate: _seciliTarih,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime(2027, 12, 31),
    );
    if (secilen != null) {
      setState(() => _seciliTarih = secilen);
    }
  }

  void _yemekSecimDegistir(int yemekId) {
    setState(() {
      if (_seciliYemekIdleri.contains(yemekId)) {
        _seciliYemekIdleri.remove(yemekId);
      } else {
        if (_seciliYemekIdleri.length >= 6) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bir menüde en fazla 6 yemek seçilebilir.')),
          );
          return;
        }
        _seciliYemekIdleri.add(yemekId);
      }
      _hataMesaji = null;
    });
  }

  Future<void> _kaydet() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_tatilMi && _seciliYemekIdleri.isEmpty) {
      setState(() => _hataMesaji = 'Tatil olmayan bir menü için en az 1 yemek seçmelisiniz.');
      return;
    }

    setState(() {
      _kaydediliyor = true;
      _hataMesaji = null;
    });

    try {
      if (widget.duzenlenecek == null) {
        await _api.createMenu(
          tarih: _seciliTarih,
          ogun: _seciliOgun,
          tatilMi: _tatilMi,
          aciklama: _aciklamaController.text,
          yemekIdleri: _seciliYemekIdleri,
        );
      } else {
        await _api.updateMenu(
          id: widget.duzenlenecek!.id,
          tarih: _seciliTarih,
          ogun: _seciliOgun,
          tatilMi: _tatilMi,
          aciklama: _aciklamaController.text,
          yemekIdleri: _seciliYemekIdleri,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.duzenlenecek == null ? 'Yeni menü oluşturuldu.' : 'Menü güncellendi.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _kaydediliyor = false;
        _hataMesaji = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final aranan = _yemekAramaController.text.trim().toLowerCase();
    final filtrelenmisYemekler = aranan.isEmpty
        ? _tumYemekler
        : _tumYemekler
            .where(
              (y) =>
                  y.ad.toLowerCase().contains(aranan) ||
                  y.kategoriAdi.toLowerCase().contains(aranan),
            )
            .toList();

    final seciliYemekNesneleri = _seciliYemekIdleri
        .map((id) => _tumYemekler.where((y) => y.id == id).firstOrNull)
        .whereType<Yemek>()
        .toList();

    final tahminiKalori = seciliYemekNesneleri.isNotEmpty &&
            seciliYemekNesneleri.every((y) => y.kalori != null)
        ? seciliYemekNesneleri.fold<int>(0, (t, y) => t + (y.kalori ?? 0))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.duzenlenecek == null ? 'Yeni Menü Ekle' : 'Menüyü Düzenle'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_hataMesaji != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _hataMesaji!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 1) Tarih seçimi
            Card(
              child: ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Menü Tarihi'),
                subtitle: Text(
                  '${_seciliTarih.day.toString().padLeft(2, '0')}.'
                  '${_seciliTarih.month.toString().padLeft(2, '0')}.'
                  '${_seciliTarih.year}',
                ),
                trailing: const TextButton(onPressed: null, child: Text('Değiştir')),
                onTap: _tarihSec,
              ),
            ),
            const SizedBox(height: 12),

            // 2) Öğün seçimi
            Text('Öğün Türü', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            SegmentedButton<OgunTuru>(
              segments: const [
                ButtonSegment(value: OgunTuru.ogle, label: Text('☀️ Öğle')),
                ButtonSegment(value: OgunTuru.aksam, label: Text('🌙 Akşam')),
                ButtonSegment(value: OgunTuru.vejetaryen, label: Text('🌱 Vejetaryen')),
              ],
              selected: {_seciliOgun},
              onSelectionChanged: (secim) => setState(() => _seciliOgun = secim.first),
            ),
            const SizedBox(height: 12),

            // 3) Tatil günü anahtarı
            Card(
              child: SwitchListTile(
                title: const Text('Resmi Tatil Günü'),
                subtitle: const Text('Tatil günlerinde yemek seçilmez, açıklama girilir.'),
                value: _tatilMi,
                onChanged: (deger) {
                  setState(() {
                    _tatilMi = deger;
                    if (_tatilMi) {
                      _seciliYemekIdleri.clear();
                    }
                    _hataMesaji = null;
                  });
                },
              ),
            ),
            const SizedBox(height: 12),

            // 4) Açıklama alanı
            TextFormField(
              controller: _aciklamaController,
              decoration: InputDecoration(
                labelText: _tatilMi ? 'Tatil Açıklaması *' : 'Açıklama (İsteğe Bağlı)',
                hintText: _tatilMi ? 'Örn. 29 Ekim Cumhuriyet Bayramı' : 'Opsiyonel not',
                border: const OutlineInputBorder(),
              ),
              validator: (val) {
                final temiz = val?.trim() ?? '';
                if (_tatilMi && temiz.isEmpty) {
                  return 'Tatil günleri için açıklama girilmelidir.';
                }
                if (temiz.length > 200) {
                  return 'Açıklama en fazla 200 karakter olabilir.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // 5) Yemek seçimi (tatil değilse)
            if (!_tatilMi) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Menü Yemekleri (${_seciliYemekIdleri.length} / 6)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  if (tahminiKalori != null)
                    Chip(
                      avatar: const Icon(Icons.local_fire_department, size: 16),
                      label: Text('$tahminiKalori kcal'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (seciliYemekNesneleri.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: seciliYemekNesneleri
                      .map(
                        (y) => InputChip(
                          label: Text(y.ad),
                          onDeleted: () => _yemekSecimDegistir(y.id),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _yemekAramaController,
                decoration: const InputDecoration(
                  hintText: 'Eklenecek yemek ara...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              if (_yemeklerYukleniyor)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Container(
                  constraints: const BoxConstraints(maxHeight: 280),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtrelenmisYemekler.length,
                    itemBuilder: (context, index) {
                      final yemek = filtrelenmisYemekler[index];
                      final secili = _seciliYemekIdleri.contains(yemek.id);
                      return CheckboxListTile(
                        dense: true,
                        value: secili,
                        title: Text(yemek.ad),
                        subtitle: Text(
                          yemek.kalori != null
                              ? '${yemek.kategoriAdi} • ${yemek.kalori} kcal'
                              : yemek.kategoriAdi,
                        ),
                        onChanged: (_) => _yemekSecimDegistir(yemek.id),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
            ],

            // 6) Kaydet butonu
            FilledButton.icon(
              onPressed: _kaydediliyor ? null : _kaydet,
              icon: _kaydediliyor
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(
                _kaydediliyor
                    ? 'Kaydediliyor...'
                    : (widget.duzenlenecek == null ? 'Menüyü Kaydet' : 'Değişiklikleri Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
