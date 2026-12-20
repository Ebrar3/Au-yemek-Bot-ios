import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/bot_adim.dart';
import '../models/menu.dart';
import '../models/yemek.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'food_detail_rating_screen.dart';

/// Seçenek / buton tabanlı etkileşimli Sohbet Botu ekranı (7. Hafta Görevi).
/// - Varsayılan olarak Bugünün Öğle Menüsü ile açılır (`/api/bot/adim?secenek=bugun_ogle`).
/// - Kullanıcı metin yazmadan seçenek butonlarıyla Akşam, Vejetaryen, Ertesi/Önceki Gün,
///   sohbet içinden hızlı yemek puanlama ve Yardım (ekip iletişim e-postası) adımlarını kullanır.
class BotScreen extends StatefulWidget {
  const BotScreen({super.key});

  @override
  State<BotScreen> createState() => _BotScreenState();
}

class _SohbetBalonu {
  final bool kullaniciMi;
  final String? kullaniciMetni;
  final BotAdimYanit? botYaniti;
  final String? bilgiMesaji;
  final bool hataMi;
  final DateTime zaman;

  _SohbetBalonu.kullanici(String metin)
      : kullaniciMi = true,
        kullaniciMetni = metin,
        botYaniti = null,
        bilgiMesaji = null,
        hataMi = false,
        zaman = DateTime.now();

  _SohbetBalonu.bot(BotAdimYanit yanit)
      : kullaniciMi = false,
        kullaniciMetni = null,
        botYaniti = yanit,
        bilgiMesaji = null,
        hataMi = false,
        zaman = DateTime.now();

  _SohbetBalonu.bilgi(String mesaj, {this.hataMi = false})
      : kullaniciMi = false,
        kullaniciMetni = null,
        botYaniti = null,
        bilgiMesaji = mesaj,
        zaman = DateTime.now();
}

class _BotScreenState extends State<BotScreen> {
  final ApiService _api = ApiService();
  final ScrollController _scrollController = ScrollController();

  final List<_SohbetBalonu> _mesajlar = [];
  BotAdimYanit? _sonYanit;
  bool _yukleniyor = false;
  final Set<int> _puanGonderilenYemekIdleri = {};

  static const _ayAdlari = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  @override
  void initState() {
    super.initState();
    _sohbetiBaslat();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _enAltaKaydir() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sohbetiBaslat() async {
    setState(() {
      _mesajlar.clear();
      _sonYanit = null;
      _puanGonderilenYemekIdleri.clear();
    });
    await _adimGetir(secenek: 'bugun_ogle');
  }

  Future<void> _secenekSec(BotSecenekButonu buton) async {
    if (_yukleniyor) return;

    setState(() {
      _mesajlar.add(_SohbetBalonu.kullanici(buton.etiket));
    });
    _enAltaKaydir();

    await _adimGetir(
      secenek: buton.kod,
      tarih: buton.hedefTarih ?? _sonYanit?.tarih,
      ogun: buton.hedefOgun?.deger ?? _sonYanit?.ogun.deger,
    );
  }

  Future<void> _adimGetir({
    required String secenek,
    DateTime? tarih,
    int? ogun,
  }) async {
    setState(() => _yukleniyor = true);

    try {
      final yanit = await _api.getBotAdimYanit(
        secenek: secenek,
        tarih: tarih,
        ogun: ogun,
      );

      if (!mounted) return;
      setState(() {
        _sonYanit = yanit;
        _mesajlar.add(_SohbetBalonu.bot(yanit));
        _yukleniyor = false;
      });
      _enAltaKaydir();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _mesajlar.add(
          _SohbetBalonu.bilgi(
            'Aü Bot sunucusuna ulaşılamadı. Web API çalışıyor mu?\n'
            '${e.toString().replaceFirst('Exception: ', '')}',
            hataMi: true,
          ),
        );
      });
      _enAltaKaydir();
    }
  }

  /// Sohbet balonu içindeki bir yemeğe tek dokunuşla (isteğe bağlı hızlı yorumla) 1–5 puan verir.
  Future<void> _hizliPuanla({
    required Yemek yemek,
    required int puan,
    required int? menuId,
  }) async {
    if (!AuthService.instance.girisYapildiMi) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hızlı puanlama için önce "Giriş" sekmesinden oturum açınız.'),
        ),
      );
      return;
    }

    if (menuId == null || menuId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu menü kaydı için puanlama yapılamıyor.'),
        ),
      );
      return;
    }

    final yorumController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final onaylandi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(yemek.ad),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ...List.generate(
                      5,
                      (i) => Icon(
                        i < puan ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$puan / 5 Yıldız',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: yorumController,
                  maxLines: 2,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Kısa Yorum (İsteğe Bağlı)',
                    hintText: 'İsterseniz kısaca yorum ekleyin...',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    final temiz = val?.trim() ?? '';
                    if (temiz.isNotEmpty && temiz.length < 3) {
                      return 'Yorum yazıyorsanız en az 3 karakter giriniz.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              icon: const Icon(Icons.send),
              label: const Text('Puanı Gönder'),
            ),
          ],
        );
      },
    );

    final yorumMetni = yorumController.text.trim();
    yorumController.dispose();

    if (onaylandi != true || !mounted) return;

    setState(() => _puanGonderilenYemekIdleri.add(yemek.id));

    try {
      await _api.createDegerlendirme(
        menuId: menuId,
        yemekId: yemek.id,
        puan: puan,
        yorum: yorumMetni.isEmpty ? null : yorumMetni,
      );

      if (!mounted) return;
      setState(() {
        _puanGonderilenYemekIdleri.remove(yemek.id);
        _mesajlar.add(
          _SohbetBalonu.bilgi(
            '✅ ${yemek.ad} için $puan/5 puanınız kaydedildi!'
            '${yorumMetni.isNotEmpty ? '\nYorumunuz: "$yorumMetni"' : ''}',
          ),
        );
      });
      _enAltaKaydir();
    } catch (e) {
      if (!mounted) return;
      setState(() => _puanGonderilenYemekIdleri.remove(yemek.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _epostaKopyala(String eposta) async {
    await Clipboard.setData(ClipboardData(text: eposta));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('İletişim adresi kopyalandı: $eposta')),
    );
  }

  String _tarihKisa(DateTime t) {
    return '${t.day} ${_ayAdlari[t.month - 1]} ${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    final butonlar = _sonYanit?.secenekButonlari ?? const <BotSecenekButonu>[];

    return Column(
      children: [
        // 1) Üst Bot Durum Başlığı
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  child: const Icon(Icons.smart_toy_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aü Bot • Yemekhane Asistanı',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        _sonYanit != null
                            ? 'Aktif Menü: ${_tarihKisa(_sonYanit!.tarih)} • ${_sonYanit!.ogunAdi}'
                            : 'Menü verileri yükleniyor...',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sohbeti Sıfırla (Bugünün Öğle Menüsü)',
                  onPressed: _yukleniyor ? null : _sohbetiBaslat,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),

        // 2) Sohbet Akışı (Kullanıcı ve Bot Balonları)
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(14),
            itemCount: _mesajlar.length + (_yukleniyor ? 1 : 0),
            itemBuilder: (context, index) {
              if (_yukleniyor && index == _mesajlar.length) {
                return const Align(
                  alignment: Alignment.centerLeft,
                  child: Card(
                    margin: EdgeInsets.symmetric(vertical: 6),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Aü Bot yanıt hazırlıyor...'),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final balon = _mesajlar[index];
              if (balon.kullaniciMi) {
                return _kullaniciBalonu(context, balon.kullaniciMetni ?? '');
              }
              if (balon.bilgiMesaji != null) {
                return _bilgiBalonu(context, balon.bilgiMesaji!, hataMi: balon.hataMi);
              }
              return _botBalonu(context, balon.botYaniti!);
            },
          ),
        ),

        // 3) Alt Seçenek Butonları Paneli (Metin yazmadan tıklanabilir yönlendirme)
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Seçenekler (Dokunarak ilerleyin)',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              if (butonlar.isEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _yukleniyor ? null : _sohbetiBaslat,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Bugünün Öğle Menüsünü Getir'),
                    ),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: butonlar
                      .map(
                        (b) => FilledButton.tonal(
                          onPressed: _yukleniyor ? null : () => _secenekSec(b),
                          child: Text(b.etiket),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kullaniciBalonu(BuildContext context, String metin) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48, top: 6, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          metin,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _bilgiBalonu(BuildContext context, String mesaj, {required bool hataMi}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(right: 36, top: 6, bottom: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: hataMi
              ? Theme.of(context).colorScheme.errorContainer
              : Colors.green.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hataMi
                ? Theme.of(context).colorScheme.error.withValues(alpha: 0.4)
                : Colors.green.shade300,
          ),
        ),
        child: Text(
          mesaj,
          style: TextStyle(
            color: hataMi
                ? Theme.of(context).colorScheme.onErrorContainer
                : Colors.green.shade900,
          ),
        ),
      ),
    );
  }

  Widget _botBalonu(BuildContext context, BotAdimYanit yanit) {
    final ogunRenk = switch (yanit.ogun) {
      OgunTuru.ogle => Colors.blue.shade50,
      OgunTuru.aksam => Colors.indigo.shade50,
      OgunTuru.vejetaryen => Colors.green.shade50,
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Card(
        margin: const EdgeInsets.only(right: 24, top: 6, bottom: 8),
        color: yanit.tatilMi ? Colors.amber.shade50 : null,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık + rozetler
              Text(
                yanit.baslik,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (!yanit.puanlamaModuMu && yanit.destekEposta == null)
                    Chip(
                      label: Text(yanit.ogunAdi),
                      backgroundColor: ogunRenk,
                      visualDensity: VisualDensity.compact,
                    ),
                  if (yanit.tatilMi)
                    const Chip(
                      avatar: Icon(Icons.celebration, size: 16, color: Colors.deepOrange),
                      label: Text('Resmi Tatil'),
                      visualDensity: VisualDensity.compact,
                    )
                  else if (yanit.toplamKalori != null)
                    Chip(
                      avatar: const Icon(Icons.local_fire_department, size: 16),
                      label: Text('${yanit.toplamKalori} kcal'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const Divider(height: 18),

              // Ana bot mesajı
              Text(
                yanit.mesaj,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
              ),

              // Yardım & Ekip İletişim E-posta Kartı
              if (yanit.destekEposta != null && yanit.destekEposta!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.support_agent, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Geliştirici Ekip İletişim',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        yanit.destekEposta!,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        onPressed: () => _epostaKopyala(yanit.destekEposta!),
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('E-posta Adresini Kopyala'),
                      ),
                    ],
                  ),
                ),
              ],

              // Sohbet İçinden Hızlı Yemek Puanlama Kartları
              if (yanit.puanlamaModuMu && yanit.yemekler.isNotEmpty) ...[
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: AuthService.instance,
                  builder: (context, _) {
                    final girisli = AuthService.instance.girisYapildiMi;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!girisli)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: const Text(
                              '💡 Hızlı puan vermek için önce alt menüden "Giriş" sekmesine gidip oturum açınız.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ...yanit.yemekler.map((yemek) {
                          final gonderiliyor = _puanGonderilenYemekIdleri.contains(yemek.id);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            yemek.ad,
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            [
                                              yemek.kategoriAdi,
                                              if (yemek.kalori != null) '${yemek.kalori} kcal',
                                              if (yemek.ortalamaPuan != null)
                                                'Ort: ⭐ ${yemek.ortalamaPuan!.toStringAsFixed(1)}',
                                            ].join(' • '),
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Yemek Detay & Yorumlar',
                                      icon: const Icon(Icons.open_in_new, size: 18),
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => FoodDetailRatingScreen(
                                            yemek: yemek,
                                            menuId: yanit.menuId,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if (gonderiliyor)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 6),
                                    child: LinearProgressIndicator(),
                                  )
                                else
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(5, (i) {
                                          final yildiz = i + 1;
                                          return InkWell(
                                            borderRadius: BorderRadius.circular(20),
                                            onTap: () => _hizliPuanla(
                                              yemek: yemek,
                                              puan: yildiz,
                                              menuId: yanit.menuId,
                                            ),
                                            child: const Padding(
                                              padding: EdgeInsets.all(4),
                                              child: Icon(
                                                Icons.star_border,
                                                color: Colors.amber,
                                                size: 26,
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                      Text(
                                        'Yıldıza dokun',
                                        style: Theme.of(context).textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
