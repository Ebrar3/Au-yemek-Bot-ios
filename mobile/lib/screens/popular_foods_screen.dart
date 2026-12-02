import 'package:flutter/material.dart';
import '../models/degerlendirme.dart';
import '../models/yemek.dart';
import '../services/api_service.dart';
import 'food_detail_rating_screen.dart';

/// En Beğenilen ve En Az Beğenilen Yemekler İstatistik Ekranı (6. Hafta Görevi).
/// Web API (/api/degerlendirmeler/istatistikler) üzerinden canlı puan sıralaması çeker.
class PopularFoodsScreen extends StatefulWidget {
  const PopularFoodsScreen({super.key});

  @override
  State<PopularFoodsScreen> createState() => _PopularFoodsScreenState();
}

class _PopularFoodsScreenState extends State<PopularFoodsScreen> {
  final ApiService _api = ApiService();
  late Future<PopulerYemeklerYanit> _istatistikFuture;
  bool _enAzGoster = false;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  void _verileriYukle() {
    _istatistikFuture = _api.getPopulerYemekler();
  }

  Color _puanRengi(double puan) {
    if (puan >= 4.0) return Colors.green.shade700;
    if (puan >= 2.5) return Colors.orange.shade700;
    return Colors.red.shade700;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(_verileriYukle);
        await _istatistikFuture;
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Yemek Memnuniyet Sıralaması',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Öğrenci puanlarına göre en çok ve en az beğenilen yemekler.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.emoji_events_outlined),
                label: Text('En Beğenilenler'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.trending_down),
                label: Text('En Az Beğenilenler'),
              ),
            ],
            selected: {_enAzGoster},
            onSelectionChanged: (secim) => setState(() => _enAzGoster = secim.first),
          ),
          const SizedBox(height: 16),
          FutureBuilder<PopulerYemeklerYanit>(
            future: _istatistikFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.cloud_off, size: 40),
                        const SizedBox(height: 8),
                        Text(
                          'İstatistikler yüklenemedi.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () => setState(_verileriYukle),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final yanit = snapshot.data!;
              final liste = _enAzGoster ? yanit.enAzBegenilenler : yanit.enBegenilenler;

              if (liste.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Henüz puanlanmış yemek bulunmuyor. Menü sekmesinden yemeklere puan verebilirsiniz.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return Column(
                children: List.generate(liste.length, (index) {
                  final item = liste[index];
                  final sira = index + 1;
                  final puanVarMi = item.degerlendirmeSayisi > 0;

                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _enAzGoster
                            ? Colors.red.shade50
                            : (sira <= 3 ? Colors.amber.shade100 : Colors.blue.shade50),
                        child: Text(
                          '#$sira',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _enAzGoster ? Colors.red.shade800 : Colors.black87,
                          ),
                        ),
                      ),
                      title: Text(item.yemekAdi),
                      subtitle: Text(
                        [
                          item.kategoriAdi,
                          if (item.kalori != null) '${item.kalori} kcal',
                          if (puanVarMi) '${item.degerlendirmeSayisi} değerlendirme',
                        ].join(' • '),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star,
                            size: 18,
                            color: puanVarMi ? Colors.amber : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            puanVarMi ? item.ortalamaPuan.toStringAsFixed(1) : '-',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: puanVarMi ? _puanRengi(item.ortalamaPuan) : Colors.grey,
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FoodDetailRatingScreen(
                            yemek: Yemek(
                              id: item.yemekId,
                              ad: item.yemekAdi,
                              kategoriId: item.kategoriId,
                              kategoriAdi: item.kategoriAdi,
                              kalori: item.kalori,
                              ortalamaPuan: puanVarMi ? item.ortalamaPuan : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }
}
