import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/berita_cubit.dart';
import '../cubits/dashboard_cubit.dart';
import '../models/dashboard_model.dart';
import '../widgets/berita_card.dart';
import '../widgets/sync_status_bar.dart';
import 'berita_page.dart';
import 'bukti_page.dart';
import 'edukasi_darurat_pages.dart';

/// Halaman Beranda: ringkasan statistik pelaporan, menu cepat, dan berita terkini.
class BerandaPage extends StatelessWidget {
  final ValueChanged<int> onSwitchTab;
  final VoidCallback onOpenLogin;
  final VoidCallback onCreateReport;

  const BerandaPage({
    super.key,
    required this.onSwitchTab,
    required this.onOpenLogin,
    required this.onCreateReport,
  });

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<DashboardCubit>().loadStats(),
          context.read<BeritaCubit>().loadBerita(),
        ]);
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildHeader(user?.name),
          const SyncStatusBar(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user == null) _buildGuestBanner(context),
                _buildStatsSection(context),
                const SizedBox(height: 20),
                Text(
                  'Layanan Utama Anpundung',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 12),
                _buildQuickMenuGrid(context),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Berita Anti-Pungli Terbaru',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onSwitchTab(3),
                      child: const Text('Lihat Semua'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildLatestNews(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String? userName) {
    final firstName = (userName == null || userName.isEmpty)
        ? 'Warga Bandung'
        : userName.split(' ').first;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset(
                  'assets/images/logo-anpundung.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.shield_rounded,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ANPUNDUNG',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      'Sistem Pelaporan Pungli Bandung',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (userName == null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  onPressed: onOpenLogin,
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: const Text('Masuk'),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Halo, $firstName!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Laporkan praktik pungutan liar di sekitar Anda dengan bukti yang aman.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestBanner(BuildContext context) {
    final tintText = AppTheme.headingColor(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.softTint(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: tintText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Masuk dengan akun Anda untuk membuat laporan pungli dan mengunggah bukti.',
              style: TextStyle(fontSize: 12.5, color: tintText),
            ),
          ),
          TextButton(onPressed: onOpenLogin, child: const Text('Login')),
        ],
      ),
    );
  }

  Widget _buildStatsSection(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final stats = switch (state) {
          DashboardLoaded(:final stats) => stats,
          _ => const DashboardStats(
            totalLaporan: 0,
            statusPending: 0,
            statusProses: 0,
            statusSelesai: 0,
          ),
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Statistik Laporan Kota Bandung',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                if (state is DashboardLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _StatTile(
                  label: 'Total',
                  value: '${stats.totalLaporan}',
                  color: AppTheme.primaryBlue,
                ),
                const SizedBox(width: 8),
                _StatTile(
                  label: 'Pending',
                  value: '${stats.statusPending}',
                  color: AppTheme.warning,
                ),
                const SizedBox(width: 8),
                _StatTile(
                  label: 'Proses',
                  value: '${stats.statusProses}',
                  color: Colors.indigo,
                ),
                const SizedBox(width: 8),
                _StatTile(
                  label: 'Selesai',
                  value: '${stats.statusSelesai}',
                  color: AppTheme.success,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickMenuGrid(BuildContext context) {
    final items = [
      (
        icon: Icons.add_moderator_rounded,
        label: 'Lapor Pungli',
        color: AppTheme.danger,
        onTap: onCreateReport,
      ),
      (
        icon: Icons.category_rounded,
        label: 'Kategori',
        color: AppTheme.primaryBlue,
        onTap: () => onSwitchTab(2),
      ),
      (
        icon: Icons.photo_library_rounded,
        label: 'Galeri Bukti',
        color: Colors.teal,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BuktiPage()),
        ),
      ),
      (
        icon: Icons.school_rounded,
        label: 'Pojok Edukasi',
        color: Colors.deepPurple,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EdukasiPage()),
        ),
      ),
      (
        icon: Icons.emergency_rounded,
        label: 'Nomor Darurat',
        color: Colors.redAccent,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DaruratPage()),
        ),
      ),
      (
        icon: Icons.support_agent_rounded,
        label: 'Kontak Admin',
        color: Colors.orange.shade800,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const KontakAdminPage()),
        ),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    backgroundColor: item.color.withValues(alpha: 0.12),
                    child: Icon(item.icon, color: item.color),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.headingColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLatestNews(BuildContext context) {
    return BlocBuilder<BeritaCubit, BeritaState>(
      builder: (context, state) {
        if (state is BeritaLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (state is BeritaError) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.wifi_off_rounded, color: AppTheme.danger),
              title: const Text('Gagal memuat berita'),
              subtitle: Text(state.message),
              trailing: TextButton(
                onPressed: () => context.read<BeritaCubit>().loadBerita(),
                child: const Text('Coba Lagi'),
              ),
            ),
          );
        }
        if (state is BeritaLoaded) {
          final preview = state.beritaList.take(3).toList();
          if (preview.isEmpty) {
            return const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada berita terpublikasi.'),
              ),
            );
          }
          return Column(
            children: preview
                .map(
                  (item) => BeritaCard(
                    berita: item,
                    isSaved: state.isSaved(item.id),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BeritaDetailPage(berita: item),
                      ),
                    ),
                    onToggleSave: () =>
                        context.read<BeritaCubit>().toggleSaved(item),
                  ),
                )
                .toList(),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.subtitleColor(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
