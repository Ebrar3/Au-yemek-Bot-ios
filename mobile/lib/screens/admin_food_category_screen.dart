import 'package:flutter/material.dart';
import '../models/kategori.dart';
import '../models/yemek.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

/// Yalnızca Yönetici rolüne açık Yemek ve Kategori Tam CRUD ekranı (5. Hafta Görevi).
/// GET/POST/PUT/DELETE işlemlerini JWT Bearer token ile Web API üzerinden gerçekleştirir.
class AdminFoodCategoryScreen extends StatefulWidget {
  const AdminFoodCategoryScreen({super.key});

  @override
  State<AdminFoodCategoryScreen> createState() => _AdminFoodCategoryScreenState();
}

class _AdminFoodCategoryScreenState extends State<AdminFoodCategoryScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  final TextEditingController _aramaController = TextEditingController();
  late final TabController _tabController;

  List<Kategori> _kategoriler = [];
  List<Yemek> _yemekler = [];
  int? _seciliKategoriFiltreId;
  bool _yukleniyor = true;
  String? _hataMesaji;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _verileriYukle();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _aramaController.dispose();
    super.dispose();
  }

  Future<void> _verileriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
    });

    try {
      final sonuclar = await Future.wait([
        _api.getKategoriler(),
        _api.getYemekler(
          kategoriId: _seciliKategoriFiltreId,
          ara: _aramaController.text,
        ),
      ]);

      if (!mounted) return;
      setState(() {
        _kategoriler = sonuclar[0] as List<Kategori>;
        _yemekler = sonuclar[1] as List<Yemek>;
      });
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

  Future<void> _sadeceYemekleriYukle() async {
    try {
      final yemekler = await _api.getYemekler(
        kategoriId: _seciliKategoriFiltreId,
        ara: _aramaController.text,
      );
      if (!mounted) return;
      setState(() {
        _yemekler = yemekler;
        _hataMesaji = null;
      });
    } catch (e) {
      if (!mounted) return;
      _bilgiGoster(e.toString().replaceFirst('Exception: ', ''), hata: true);
    }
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

  // ------------------------------------------------------------------ Yemek Formu (Ekle / Güncelle)

  Future<void> _yemekFormuAc({Yemek? duzenlenecek}) async {
    if (_kategoriler.isEmpty) {
      _bilgiGoster('Önce en az bir kategori tanımlanmalıdır.', hata: true);
      return;
    }

    final formKey = GlobalKey<FormState>();
    final adController = TextEditingController(text: duzenlenecek?.ad ?? '');
    final kaloriController = TextEditingController(
      text: duzenlenecek?.kalori?.toString() ?? '',
    );
    int seciliKategoriId = duzenlenecek?.kategoriId ?? _kategoriler.first.id;
    if (!_kategoriler.any((k) => k.id == seciliKategoriId)) {
      seciliKategoriId = _kategoriler.first.id;
    }

    bool kaydediliyor = false;
    String? formHatasi;

    final basarili = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(duzenlenecek == null ? 'Yeni Yemek Ekle' : 'Yemeği Düzenle'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (formHatasi != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            formHatasi!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: adController,
                        decoration: const InputDecoration(
                          labelText: 'Yemek Adı *',
                          hintText: 'Örn. Mercimek Çorbası',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final temiz = val?.trim() ?? '';
                          if (temiz.length < 2) {
                            return 'Yemek adı en az 2 karakter olmalıdır.';
                          }
                          if (temiz.length > 150) {
                            return 'Yemek adı en fazla 150 karakter olabilir.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: seciliKategoriId,
                        decoration: const InputDecoration(
                          labelText: 'Kategori *',
                          border: OutlineInputBorder(),
                        ),
                        items: _kategoriler
                            .map(
                              (k) => DropdownMenuItem(
                                value: k.id,
                                child: Text('${k.sira}. ${k.ad}'),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => seciliKategoriId = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: kaloriController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kalori (kcal) – İsteğe Bağlı',
                          hintText: 'Örn. 240',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final temiz = val?.trim() ?? '';
                          if (temiz.isEmpty) return null;
                          final sayi = int.tryParse(temiz);
                          if (sayi == null) {
                            return 'Kalori geçerli bir tam sayı olmalıdır.';
                          }
                          if (sayi < 0 || sayi > 3000) {
                            return 'Kalori 0 ile 3000 kcal arasında olmalıdır.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: kaydediliyor ? null : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('İptal'),
                ),
                FilledButton.icon(
                  onPressed: kaydediliyor
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() {
                            kaydediliyor = true;
                            formHatasi = null;
                          });

                          final kaloriMetin = kaloriController.text.trim();
                          final kalori = kaloriMetin.isEmpty ? null : int.parse(kaloriMetin);

                          try {
                            if (duzenlenecek == null) {
                              await _api.createYemek(
                                ad: adController.text,
                                kategoriId: seciliKategoriId,
                                kalori: kalori,
                              );
                            } else {
                              await _api.updateYemek(
                                id: duzenlenecek.id,
                                ad: adController.text,
                                kategoriId: seciliKategoriId,
                                kalori: kalori,
                              );
                            }
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(true);
                            }
                          } catch (e) {
                            setDialogState(() {
                              kaydediliyor = false;
                              formHatasi = e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  icon: kaydediliyor
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(duzenlenecek == null ? 'Ekle' : 'Güncelle'),
                ),
              ],
            );
          },
        );
      },
    );

    adController.dispose();
    kaloriController.dispose();

    if (basarili == true) {
      _bilgiGoster(
        duzenlenecek == null ? 'Yeni yemek eklendi.' : 'Yemek güncellendi.',
      );
      await _verileriYukle();
    }
  }

  Future<void> _yemekSil(Yemek yemek) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yemeği Sil'),
        content: Text('"${yemek.ad}" yemeğini silmek istediğinize emin misiniz?'),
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
      await _api.deleteYemek(yemek.id);
      _bilgiGoster('"${yemek.ad}" silindi.');
      await _verileriYukle();
    } catch (e) {
      _bilgiGoster(e.toString().replaceFirst('Exception: ', ''), hata: true);
    }
  }

  // ------------------------------------------------------------------ Kategori Formu (Ekle / Güncelle)

  Future<void> _kategoriFormuAc({Kategori? duzenlenecek}) async {
    final formKey = GlobalKey<FormState>();
    final adController = TextEditingController(text: duzenlenecek?.ad ?? '');
    final siraController = TextEditingController(
      text: (duzenlenecek?.sira ?? (_kategoriler.length + 1)).toString(),
    );

    bool kaydediliyor = false;
    String? formHatasi;

    final basarili = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(duzenlenecek == null ? 'Yeni Kategori Ekle' : 'Kategoriyi Düzenle'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (formHatasi != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          formHatasi!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: adController,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Adı *',
                        hintText: 'Örn. Salata / İçecek',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final temiz = val?.trim() ?? '';
                        if (temiz.length < 2) {
                          return 'Kategori adı en az 2 karakter olmalıdır.';
                        }
                        if (temiz.length > 60) {
                          return 'Kategori adı en fazla 60 karakter olabilir.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: siraController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Sıra (1–10) *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final sayi = int.tryParse(val?.trim() ?? '');
                        if (sayi == null || sayi < 1 || sayi > 10) {
                          return 'Sıra 1 ile 10 arasında tam sayı olmalıdır.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: kaydediliyor ? null : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('İptal'),
                ),
                FilledButton.icon(
                  onPressed: kaydediliyor
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() {
                            kaydediliyor = true;
                            formHatasi = null;
                          });

                          try {
                            final sira = int.parse(siraController.text.trim());
                            if (duzenlenecek == null) {
                              await _api.createKategori(ad: adController.text, sira: sira);
                            } else {
                              await _api.updateKategori(
                                id: duzenlenecek.id,
                                ad: adController.text,
                                sira: sira,
                              );
                            }
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(true);
                            }
                          } catch (e) {
                            setDialogState(() {
                              kaydediliyor = false;
                              formHatasi = e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  icon: kaydediliyor
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(duzenlenecek == null ? 'Ekle' : 'Güncelle'),
                ),
              ],
            );
          },
        );
      },
    );

    adController.dispose();
    siraController.dispose();

    if (basarili == true) {
      _bilgiGoster(
        duzenlenecek == null ? 'Yeni kategori eklendi.' : 'Kategori güncellendi.',
      );
      await _verileriYukle();
    }
  }

  Future<void> _kategoriSil(Kategori kategori) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kategoriyi Sil'),
        content: Text('"${kategori.ad}" kategorisini silmek istediğinize emin misiniz?'),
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
      await _api.deleteKategori(kategori.id);
      _bilgiGoster('"${kategori.ad}" silindi.');
      await _verileriYukle();
    } catch (e) {
      _bilgiGoster(e.toString().replaceFirst('Exception: ', ''), hata: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.instance.yoneticiMi) {
      return Scaffold(
        appBar: AppBar(title: const Text('Yemek ve Kategori Yönetimi')),
        body: const Center(
          child: Text('Bu ekran yalnızca Yönetici rolüne açıktır.'),
        ),
      );
    }

    final yemekSekmesinde = _tabController.index == 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yemek & Kategori Yönetimi'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _verileriYukle,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: const Icon(Icons.fastfood), text: 'Yemekler (${_yemekler.length})'),
            Tab(icon: const Icon(Icons.category), text: 'Kategoriler (${_kategoriler.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => yemekSekmesinde ? _yemekFormuAc() : _kategoriFormuAc(),
        icon: const Icon(Icons.add),
        label: Text(yemekSekmesinde ? 'Yeni Yemek' : 'Yeni Kategori'),
      ),
      body: _yukleniyor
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
                          onPressed: _verileriYukle,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _yemeklerSekmesi(),
                    _kategorilerSekmesi(),
                  ],
                ),
    );
  }

  Widget _yemeklerSekmesi() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _aramaController,
            decoration: InputDecoration(
              hintText: 'Yemek ara (ör. çorba, pilav)...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _aramaController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _aramaController.clear();
                        _sadeceYemekleriYukle();
                      },
                    )
                  : null,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onSubmitted: (_) => _sadeceYemekleriYukle(),
            onChanged: (_) => _sadeceYemekleriYukle(),
          ),
        ),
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
                  selected: _seciliKategoriFiltreId == null,
                  onSelected: (_) {
                    setState(() => _seciliKategoriFiltreId = null);
                    _sadeceYemekleriYukle();
                  },
                ),
              ),
              ..._kategoriler.map(
                (k) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(k.ad),
                    selected: _seciliKategoriFiltreId == k.id,
                    onSelected: (_) {
                      setState(() => _seciliKategoriFiltreId = k.id);
                      _sadeceYemekleriYukle();
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _yemekler.isEmpty
              ? const Center(child: Text('Kriterlere uygun yemek bulunamadı.'))
              : RefreshIndicator(
                  onRefresh: _verileriYukle,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: _yemekler.length,
                    itemBuilder: (context, index) {
                      final yemek = _yemekler[index];
                      return Card(
                        child: ListTile(
                          title: Text(yemek.ad),
                          subtitle: Text(
                            yemek.kalori != null
                                ? '${yemek.kategoriAdi} • ${yemek.kalori} kcal'
                                : '${yemek.kategoriAdi} • Kalori belirtilmemiş',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Düzenle',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _yemekFormuAc(duzenlenecek: yemek),
                              ),
                              IconButton(
                                tooltip: 'Sil',
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                onPressed: () => _yemekSil(yemek),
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
    );
  }

  Widget _kategorilerSekmesi() {
    if (_kategoriler.isEmpty) {
      return const Center(child: Text('Henüz kategori tanımlanmamış.'));
    }

    return RefreshIndicator(
      onRefresh: _verileriYukle,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: _kategoriler.length,
        itemBuilder: (context, index) {
          final kategori = _kategoriler[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${kategori.sira}')),
              title: Text(kategori.ad),
              subtitle: Text('Sıra: ${kategori.sira} • Bağlı yemek: ${kategori.yemekSayisi}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Düzenle',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _kategoriFormuAc(duzenlenecek: kategori),
                  ),
                  IconButton(
                    tooltip: 'Sil',
                    icon: Icon(
                      Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: () => _kategoriSil(kategori),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
