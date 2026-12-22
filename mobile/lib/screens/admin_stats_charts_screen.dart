import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/degerlendirme.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

/// Yalnızca Yönetici rolüne açık Puan ve Memnuniyet İstatistik Grafikleri Ekranı (8. Hafta Görevi).
/// `fl_chart` ile Kategori Ortalamaları (BarChart), 1–5 Yıldız Dağılımı (PieChart)
/// ve Günlük Memnuniyet Trendi (LineChart) grafiklerini canlı Web API verisiyle çizer.
class AdminStatsChartsScreen extends StatefulWidget {
  const AdminStatsChartsScreen({super.key});

  @override
  State<AdminStatsChartsScreen> createState() => _AdminStatsChartsScreenState();
}

class _AdminStatsChartsScreenState extends State<AdminStatsChartsScreen> {
  final ApiService _api = ApiService();
  late Future<YonetimIstatistikOzeti> _ozetFuture;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  void _verileriYukle() {
    _ozetFuture = _api.getYonetimIstatistikOzeti();
  }

  Color _yildizRengi(int puan) {
    return switch (puan) {
      5 => const Color(0xFF2E7D32),
      4 => const Color(0xFF558B2F),
      3 => const Color(0xFFF9A825),
      2 => const Color(0xFFEF6C00),
      _ => const Color(0xFFC62828),
    };
  }

  String _kisaKategori(String ad) {
    if (ad.contains('Çorba')) return 'Çorba';
    if (ad.contains('Ana')) return 'Ana Yemek';
    if (ad.contains('Yardımcı')) return 'Yardımcı';
    if (ad.contains('Tatlı') || ad.contains('Salata')) return 'Tatlı/Salata';
    return ad.length > 10 ? '${ad.substring(0, 10)}…' : ad;
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.instance.yoneticiMi) {
      return Scaffold(
        appBar: AppBar(title: const Text('Memnuniyet İstatistikleri')),
        body: const Center(
          child: Text('Bu ekran yalnızca Yönetici rolüne açıktır.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Puan & Memnuniyet Grafikleri'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: () => setState(_verileriYukle),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_verileriYukle);
          await _ozetFuture;
        },
        child: FutureBuilder<YonetimIstatistikOzeti>(
          future: _ozetFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(Icons.cloud_off, size: 44),
                          const SizedBox(height: 10),
                          Text(
                            'İstatistik verileri alınamadı:\n'
                            '${snapshot.error.toString().replaceFirst('Exception: ', '')}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => setState(_verileriYukle),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            final ozet = snapshot.data!;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1) KPI Özet Kartları
                _kpiIzgarasi(context, ozet),
                const SizedBox(height: 16),

                // 2) Grafik 1: Kategori Bazlı Memnuniyet Ortalamaları (BarChart)
                _kategoriBarGrafigiKarti(context, ozet.kategoriOrtalamalari),
                const SizedBox(height: 16),

                // 3) Grafik 2: 1–5 Yıldız Puan Dağılımı (PieChart)
                _yildizPastaGrafigiKarti(context, ozet.puanDagilimi, ozet.onayliSayisi),
                const SizedBox(height: 16),

                // 4) Grafik 3: Günlük Ortalama Puan Trendi (LineChart)
                _gunlukTrendCizgiGrafigiKarti(context, ozet.gunlukTrend),
                const SizedBox(height: 16),

                // 5) En Yüksek & En Düşük Puanlı Yemekler Özeti
                _oneCikanYemeklerKarti(
                  context,
                  baslik: '🏆 En Yüksek Puanlı 5 Yemek',
                  liste: ozet.enBegenilenler,
                  olumlu: true,
                ),
                const SizedBox(height: 12),
                _oneCikanYemeklerKarti(
                  context,
                  baslik: '📉 Geliştirilmesi Gereken 5 Yemek',
                  liste: ozet.enAzBegenilenler,
                  olumlu: false,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _kpiIzgarasi(BuildContext context, YonetimIstatistikOzeti ozet) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        _kpiKarti(
          context,
          ikon: Icons.star_rounded,
          renk: Colors.amber.shade700,
          baslik: 'Genel Ortalama',
          deger: '${ozet.genelOrtalamaPuan.toStringAsFixed(2)} / 5.0',
        ),
        _kpiKarti(
          context,
          ikon: Icons.how_to_vote_outlined,
          renk: Theme.of(context).colorScheme.primary,
          baslik: 'Toplam Değerlendirme',
          deger: '${ozet.toplamDegerlendirme} oy',
        ),
        _kpiKarti(
          context,
          ikon: Icons.verified_outlined,
          renk: Colors.green.shade700,
          baslik: 'Onaylı / Bekleyen',
          deger: '${ozet.onayliSayisi} / ${ozet.bekleyenSayisi}',
        ),
        _kpiKarti(
          context,
          ikon: Icons.restaurant_menu,
          renk: Colors.deepPurple.shade600,
          baslik: 'Puanlanan Yemek',
          deger: '${ozet.degerlendirilenYemekSayisi} yemek',
        ),
      ],
    );
  }

  Widget _kpiKarti(
    BuildContext context, {
    required IconData ikon,
    required Color renk,
    required String baslik,
    required String deger,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(ikon, color: renk, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    baslik,
                    style: Theme.of(context).textTheme.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              deger,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kategoriBarGrafigiKarti(
    BuildContext context,
    List<KategoriPuanItem> kategoriler,
  ) {
    final renkler = [
      const Color(0xFF1A3C6E),
      const Color(0xFF2E7D32),
      const Color(0xFFEF6C00),
      const Color(0xFF6A1B9A),
      const Color(0xFF00838F),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kategori Bazlı Ortalama Memnuniyet (BarChart)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Her yemek kategorisinin 5 üzerinden ortalama puanı',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (kategoriler.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Grafik için henüz onaylı değerlendirme yok.')),
              )
            else
              SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    maxY: 5,
                    minY: 0,
                    gridData: const FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 1,
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, _, rod, __) {
                          final kat = kategoriler[group.x.toInt()];
                          return BarTooltipItem(
                            '${kat.kategoriAdi}\n'
                            '${kat.ortalamaPuan.toStringAsFixed(2)} / 5.0 (${kat.degerlendirmeSayisi} oy)',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (val, _) => Text(
                            val.toInt().toString(),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 36,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= kategoriler.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _kisaKategori(kategoriler[idx].kategoriAdi),
                                style: const TextStyle(fontSize: 11),
                                textAlign: TextAlign.center,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(kategoriler.length, (i) {
                      final kat = kategoriler[i];
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: kat.ortalamaPuan,
                            width: 28,
                            color: renkler[i % renkler.length],
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: 5,
                              color: Colors.grey.shade200,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _yildizPastaGrafigiKarti(
    BuildContext context,
    List<PuanDagilimItem> dagilim,
    int toplamOnayli,
  ) {
    final doluDilimler = dagilim.where((d) => d.adet > 0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1–5 Yıldız Puan Dağılımı (PieChart)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Onaylı öğrenci değerlendirmelerinin yıldız oranları',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (toplamOnayli == 0 || doluDilimler.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Pasta grafiği için henüz onaylı oy yok.')),
              )
            else
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 190,
                      child: PieChart(
                        PieChartData(
                          centerSpaceRadius: 34,
                          sectionsSpace: 2,
                          sections: doluDilimler.map((d) {
                            final yuzde = (d.adet / toplamOnayli) * 100;
                            return PieChartSectionData(
                              value: d.adet.toDouble(),
                              color: _yildizRengi(d.puan),
                              radius: 56,
                              title: '%${yuzde.toStringAsFixed(0)}',
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: dagilim.reversed.map((d) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: _yildizRengi(d.puan),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${d.puan} Yıldız',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                '${d.adet}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _gunlukTrendCizgiGrafigiKarti(
    BuildContext context,
    List<GunlukPuanTrendItem> trend,
  ) {
    final anaRenk = Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Günlük Memnuniyet Trendi (LineChart)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Son günlere ait ortalama yemek memnuniyet puanı değişimi',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (trend.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Trend grafiği için yeterli günlük veri yok.')),
              )
            else
              SizedBox(
                height: 210,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: 5,
                    gridData: const FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 1,
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (val, _) => Text(
                            val.toInt().toString(),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 30,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= trend.length) {
                              return const SizedBox.shrink();
                            }
                            final t = trend[idx].tarih;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '${t.day}.${t.month}',
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        color: anaRenk,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: anaRenk.withValues(alpha: 0.16),
                        ),
                        spots: List.generate(
                          trend.length,
                          (i) => FlSpot(i.toDouble(), trend[i].ortalamaPuan),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _oneCikanYemeklerKarti(
    BuildContext context, {
    required String baslik,
    required List<YemekPuanIstatistik> liste,
    required bool olumlu,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              baslik,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(),
            if (liste.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Kayıtlı veri bulunmuyor.'),
              )
            else
              ...liste.map(
                (y) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(y.yemekAdi),
                  subtitle: Text('${y.kategoriAdi} • ${y.degerlendirmeSayisi} oy'),
                  trailing: Chip(
                    label: Text(
                      '⭐ ${y.ortalamaPuan.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: olumlu ? Colors.green.shade800 : Colors.red.shade800,
                      ),
                    ),
                    backgroundColor: olumlu ? Colors.green.shade50 : Colors.red.shade50,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
