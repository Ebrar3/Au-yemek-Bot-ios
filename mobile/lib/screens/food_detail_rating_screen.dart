import 'package:flutter/material.dart';
import '../models/degerlendirme.dart';
import '../models/yemek.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

/// Yemek Detay, 1–5 Yıldız Puanlama ve Form Doğrulamalı Yorum Ekleme Ekranı (6. Hafta Görevi).
class FoodDetailRatingScreen extends StatefulWidget {
  final Yemek yemek;
  final int? menuId;

  const FoodDetailRatingScreen({
    super.key,
    required this.yemek,
    this.menuId,
  });

  @override
  State<FoodDetailRatingScreen> createState() => _FoodDetailRatingScreenState();
}

class _FoodDetailRatingScreenState extends State<FoodDetailRatingScreen> {
  final ApiService _api = ApiService();
  final _formKey = GlobalKey<FormState>();
  final _yorumController = TextEditingController();

  int _secilenPuan = 5;
  bool _gonderiliyor = false;
  bool _yorumlarYukleniyor = true;
  String? _formHatasi;
  String? _yorumYuklemeHatasi;
  List<Degerlendirme> _yorumlar = [];

  static const _puanEtiketleri = {
    1: 'Çok Kötü',
    2: 'Geliştirilmeli',
    3: 'Orta',
    4: 'İyi',
    5: 'Harika!',
  };

  @override
  void initState() {
    super.initState();
    _yorumlariYukle();
  }

  @override
  void dispose() {
    _yorumController.dispose();
    super.dispose();
  }

  Future<void> _yorumlariYukle() async {
    setState(() {
      _yorumlarYukleniyor = true;
      _yorumYuklemeHatasi = null;
    });

    try {
      final liste = await _api.getYemekDegerlendirmeleri(widget.yemek.id);
      if (!mounted) return;
      setState(() => _yorumlar = liste);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _yorumYuklemeHatasi = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _yorumlarYukleniyor = false);
      }
    }
  }

  Future<void> _degerlendirmeGonder() async {
    if (!_formKey.currentState!.validate()) return;

    if (!AuthService.instance.girisYapildiMi) {
      setState(() {
        _formHatasi = 'Puan ve yorum göndermek için önce Giriş sekmesinden oturum açınız.';
      });
      return;
    }

    setState(() {
      _gonderiliyor = true;
      _formHatasi = null;
    });

    try {
      int aktifMenuId = widget.menuId ?? 0;
      if (aktifMenuId == 0) {
        final bugunMenu = await _api.getGunlukMenu();
        aktifMenuId = bugunMenu.id;
      }

      await _api.createDegerlendirme(
        menuId: aktifMenuId,
        yemekId: widget.yemek.id,
        puan: _secilenPuan,
        yorum: _yorumController.text,
      );

      if (!mounted) return;
      _yorumController.clear();
      setState(() => _secilenPuan = 5);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Değerlendirmeniz başarıyla kaydedildi!'),
        ),
      );
      await _yorumlariYukle();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _formHatasi = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _gonderiliyor = false);
      }
    }
  }

  double? get _guncelOrtalamaPuan {
    if (_yorumlar.isNotEmpty) {
      final toplam = _yorumlar.fold<int>(0, (t, d) => t + d.puan);
      return toplam / _yorumlar.length;
    }
    return widget.yemek.ortalamaPuan;
  }

  String _tarihBicimlendir(DateTime t) {
    final yerel = t.toLocal();
    return '${yerel.day.toString().padLeft(2, '0')}.'
        '${yerel.month.toString().padLeft(2, '0')}.'
        '${yerel.year} '
        '${yerel.hour.toString().padLeft(2, '0')}:'
        '${yerel.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ortalama = _guncelOrtalamaPuan;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.yemek.ad),
        actions: [
          IconButton(
            tooltip: 'Yorumları Yenile',
            onPressed: _yorumlariYukle,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: AuthService.instance,
        builder: (context, _) {
          final girisli = AuthService.instance.girisYapildiMi;

          return RefreshIndicator(
            onRefresh: _yorumlariYukle,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1) Yemek Özet Kartı
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.yemek.ad,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(
                              avatar: const Icon(Icons.category_outlined, size: 18),
                              label: Text(widget.yemek.kategoriAdi),
                            ),
                            Chip(
                              avatar: const Icon(Icons.local_fire_department, size: 18),
                              label: Text(
                                widget.yemek.kalori != null
                                    ? '${widget.yemek.kalori} kcal'
                                    : 'Kalori Bilgisi Yok',
                              ),
                            ),
                            Chip(
                              avatar: const Icon(Icons.star, color: Colors.amber, size: 18),
                              label: Text(
                                ortalama != null
                                    ? '${ortalama.toStringAsFixed(1)} / 5.0 (${_yorumlar.length} oy)'
                                    : 'Henüz puanlanmadı',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2) Puanlama ve Yorum Formu
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Bu Yemeği Değerlendir',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 8),
                          if (!girisli) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.amber.shade300),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.info_outline, color: Colors.deepOrange),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Puan ve yorum göndermek için alt menüdeki "Giriş" sekmesinden oturum açınız.',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (_formHatasi != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _formHatasi!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Etkileşimli 1–5 Yıldız Seçici
                          Center(
                            child: Column(
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(5, (index) {
                                    final yildiz = index + 1;
                                    final secili = yildiz <= _secilenPuan;
                                    return IconButton(
                                      tooltip: '$yildiz Yıldız',
                                      iconSize: 36,
                                      onPressed: () => setState(() => _secilenPuan = yildiz),
                                      icon: Icon(
                                        secili ? Icons.star : Icons.star_border,
                                        color: secili ? Colors.amber : Colors.grey,
                                      ),
                                    );
                                  }),
                                ),
                                Text(
                                  '$_secilenPuan / 5 • ${_puanEtiketleri[_secilenPuan]}',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Yorum Alanı (Doğrulamalı)
                          TextFormField(
                            controller: _yorumController,
                            maxLines: 3,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              labelText: 'Yorumunuz (İsteğe Bağlı)',
                              hintText: 'Lezzet, porsiyon veya sıcaklık hakkındaki görüşünüz...',
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) {
                              final temiz = val?.trim() ?? '';
                              if (temiz.isNotEmpty && temiz.length < 3) {
                                return 'Yorum yazıyorsanız en az 3 karakter giriniz.';
                              }
                              if (temiz.length > 500) {
                                return 'Yorum en fazla 500 karakter olabilir.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: (!girisli || _gonderiliyor) ? null : _degerlendirmeGonder,
                            icon: _gonderiliyor
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.send),
                            label: Text(
                              _gonderiliyor ? 'Gönderiliyor...' : 'Değerlendirmeyi Gönder',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 3) Öğrenci Yorumları Listesi
                Text(
                  'Öğrenci Değerlendirmeleri (${_yorumlar.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                if (_yorumlarYukleniyor)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_yorumYuklemeHatasi != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            'Yorumlar şu an yüklenemedi:\n$_yorumYuklemeHatasi',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _yorumlariYukle,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_yorumlar.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Bu yemek için henüz değerlendirme yapılmamış. İlk puanı sen ver!',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ..._yorumlar.map(
                    (d) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    d.kullaniciAdi,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    5,
                                    (i) => Icon(
                                      i < d.puan ? Icons.star : Icons.star_border,
                                      size: 16,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _tarihBicimlendir(d.tarih),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (d.yorum != null && d.yorum!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(d.yorum!),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
