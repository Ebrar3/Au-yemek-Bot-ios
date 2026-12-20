import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'admin_comment_moderation_screen.dart';
import 'admin_excel_upload_screen.dart';
import 'admin_food_category_screen.dart';
import 'admin_menu_management_screen.dart';
import 'admin_stats_charts_screen.dart';

/// Yalnızca Yönetici rolüne açık Yönetim Paneli Ana Ekranı (4–5. Hafta).
class AdminPanelScreen extends StatelessWidget {
  const AdminPanelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final auth = AuthService.instance;

        if (!auth.girisYapildiMi || !auth.yoneticiMi) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_person, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        'Yönetici Yetkisi Gerekli',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        auth.girisYapildiMi
                            ? 'Aktif hesabınız (${auth.aktifKullanici!.rol}) bu ekrana erişemez. Yönetim ekranları yalnızca "Yönetici" rolüne açıktır.'
                            : 'Yönetim ekranlarına erişmek için lütfen Giriş sekmesinden "Yönetici" hesabıyla oturum açınız.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.amber.shade50,
              child: ListTile(
                leading: const Icon(Icons.verified_user, color: Colors.deepOrange),
                title: Text('Aktif Yönetici: ${auth.aktifKullanici!.adSoyad}'),
                subtitle: Text('${auth.aktifKullanici!.eposta} • Rol: ${auth.aktifKullanici!.rol}'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Yönetici Paneli (Yalnızca Yönetici Rolü)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: const Text('Menü Yönetimi (CRUD)'),
                subtitle: const Text('Günlük öğle, akşam ve vejetaryen menülerini ekle, düzenle veya sil'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminMenuManagementScreen()),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.fastfood),
                title: const Text('Yemek ve Kategori Yönetimi (CRUD)'),
                subtitle: const Text('Yemekleri, kategorileri ve kalori değerlerini ekle, düzenle veya sil'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminFoodCategoryScreen()),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.upload_file),
                title: const Text('Aylık Excel Menü Yükleme'),
                subtitle: const Text('Üniversitenin öğle/akşam/vejetaryen Excel dosyalarını içe aktar ve geçmişi gör'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminExcelUploadScreen()),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.rate_review),
                title: const Text('Öğrenci Yorum Moderasyonu'),
                subtitle: const Text('Yapılan yorumları onayla, onayını kaldır veya sil'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminCommentModerationScreen(),
                  ),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.bar_chart_rounded),
                title: const Text('Puan ve Memnuniyet İstatistikleri (Grafikler)'),
                subtitle: const Text('Kategori ortalamaları, 1–5 yıldız dağılımı ve günlük trend (fl_chart)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminStatsChartsScreen(),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
