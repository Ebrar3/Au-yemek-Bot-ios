import 'package:flutter/material.dart';
import '../models/degerlendirme.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

/// Yalnızca Yönetici rolüne açık Öğrenci Yorum Moderasyonu (Onayla / Kaldır / Sil) Ekranı (6. Hafta Görevi).
class AdminCommentModerationScreen extends StatefulWidget {
  const AdminCommentModerationScreen({super.key});

  @override
  State<AdminCommentModerationScreen> createState() => _AdminCommentModerationScreenState();
}

class _AdminCommentModerationScreenState extends State<AdminCommentModerationScreen> {
  final ApiService _api = ApiService();

  /// null = Tümü, false = Onay Bekleyenler, true = Onaylılar
  bool? _onayFiltresi;
  List<Degerlendirme> _degerlendirmeler = [];
  bool _yukleniyor = true;
  String? _hataMesaji;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  Future<void> _verileriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
    });

    try {
      final liste = await _api.getModerasyonDegerlendirmeleri(
        onaylandi: _onayFiltresi,
      );
      if (!mounted) return;
      setState(() => _degerlendirmeler = liste);
    } catch (e) {
      if (!mounted) return;
      setState(() => _hataMesaji = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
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

  Future<void> _onayDegistir(Degerlendirme item, bool yeniDurum) async {
    try {
      await _api.updateDegerlendirmeOnay(id: item.id, onaylandi: yeniDurum);
      _bilgiGoster(
        yeniDurum ? 'Yorum onaylandı ve yayına alındı.' : 'Yorumun onayı kaldırıldı.',
      );
      await _verileriYukle();
    } catch (e) {
      _bilgiGoster(e.toString().replaceFirst('Exception: ', ''), hata: true);
    }
  }

  Future<void> _yorumSil(Degerlendirme item) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yorumu Sil'),
        content: Text(
          '"${item.kullaniciAdi}" kullanıcısının "${item.yemekAdi}" değerlendirmesini kalıcı olarak silmek istediğinize emin misiniz?',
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
      await _api.deleteDegerlendirme(item.id);
      _bilgiGoster('Değerlendirme silindi.');
      await _verileriYukle();
    } catch (e) {
      _bilgiGoster(e.toString().replaceFirst('Exception: ', ''), hata: true);
    }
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
    if (!AuthService.instance.yoneticiMi) {
      return Scaffold(
        appBar: AppBar(title: const Text('Öğrenci Yorum Moderasyonu')),
        body: const Center(
          child: Text('Bu ekran yalnızca Yönetici rolüne açıktır.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Öğrenci Yorum Moderasyonu'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _verileriYukle,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filtre çubuğu
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tümü'),
                  selected: _onayFiltresi == null,
                  onSelected: (_) {
                    setState(() => _onayFiltresi = null);
                    _verileriYukle();
                  },
                ),
                ChoiceChip(
                  label: const Text('Onay Bekleyen'),
                  selected: _onayFiltresi == false,
                  onSelected: (_) {
                    setState(() => _onayFiltresi = false);
                    _verileriYukle();
                  },
                ),
                ChoiceChip(
                  label: const Text('Onaylı'),
                  selected: _onayFiltresi == true,
                  onSelected: (_) {
                    setState(() => _onayFiltresi = true);
                    _verileriYukle();
                  },
                ),
              ],
            ),
          ),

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
                                onPressed: _verileriYukle,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Tekrar Dene'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _degerlendirmeler.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Seçili filtrede öğrenci değerlendirmesi bulunamadı.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _verileriYukle,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _degerlendirmeler.length,
                              itemBuilder: (context, index) {
                                final item = _degerlendirmeler[index];
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.yemekAdi.isNotEmpty
                                                    ? item.yemekAdi
                                                    : 'Yemek #${item.yemekId}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                            Chip(
                                              label: Text(
                                                item.onaylandi ? 'Onaylı' : 'Onay Bekliyor',
                                              ),
                                              backgroundColor: item.onaylandi
                                                  ? Colors.green.shade100
                                                  : Colors.orange.shade100,
                                              visualDensity: VisualDensity.compact,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              '${item.kullaniciAdi} • ${_tarihBicimlendir(item.tarih)}',
                                              style: Theme.of(context).textTheme.bodySmall,
                                            ),
                                            const Spacer(),
                                            ...List.generate(
                                              5,
                                              (i) => Icon(
                                                i < item.puan ? Icons.star : Icons.star_border,
                                                size: 16,
                                                color: Colors.amber,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (item.yorum != null &&
                                            item.yorum!.trim().isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(item.yorum!),
                                        ],
                                        const Divider(height: 20),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            if (item.onaylandi)
                                              OutlinedButton.icon(
                                                onPressed: () => _onayDegistir(item, false),
                                                icon: const Icon(Icons.visibility_off_outlined, size: 18),
                                                label: const Text('Onayı Kaldır'),
                                              )
                                            else
                                              FilledButton.tonalIcon(
                                                onPressed: () => _onayDegistir(item, true),
                                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                                label: const Text('Onayla'),
                                              ),
                                            const SizedBox(width: 8),
                                            OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    Theme.of(context).colorScheme.error,
                                              ),
                                              onPressed: () => _yorumSil(item),
                                              icon: const Icon(Icons.delete_outline, size: 18),
                                              label: const Text('Sil'),
                                            ),
                                          ],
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
