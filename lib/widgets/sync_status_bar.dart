import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/berita_cubit.dart';
import '../cubits/bukti_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/dashboard_cubit.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/theme_cubit.dart';

/// Bar status Online/Offline, waktu sinkronisasi terakhir, tombol sync, dan toggle tema Terang/Gelap.
class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({super.key});

  String _formatSync(DateTime? date) {
    if (date == null) return '-';
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final jam = date.hour.toString().padLeft(2, '0');
    final menit = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${bulan[date.month - 1]} ${date.year}, $jam:$menit';
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityCubit>().state;
    final dashState = context.watch<DashboardCubit>().state;
    final lapState = context.watch<LaporanCubit>().state;
    final katState = context.watch<KategoriCubit>().state;
    final isDark = context.watch<ThemeCubit>().isDark;

    final bool apiOffline = (dashState is DashboardLoaded && dashState.isOffline) ||
        (lapState is LaporanLoaded && lapState.isOffline) ||
        (katState is KategoriLoaded && katState.isOffline);
    final bool isSyncing = (dashState is DashboardLoaded && dashState.isSyncing) ||
        (lapState is LaporanLoaded && lapState.isSyncing);

    DateTime? lastSync;
    if (lapState is LaporanLoaded && lapState.lastSync != null) {
      lastSync = lapState.lastSync;
    } else if (dashState is DashboardLoaded && dashState.lastSync != null) {
      lastSync = dashState.lastSync;
    } else if (katState is KategoriLoaded && katState.lastSync != null) {
      lastSync = katState.lastSync;
    }

    final offline = !isOnline || apiOffline;
    final color = offline ? AppTheme.danger : AppTheme.success;

    final text = isSyncing
        ? 'Menyinkronkan data...'
        : offline
            ? 'Offline • data terakhir ${_formatSync(lastSync)}'
            : 'Online • sinkron ${_formatSync(lastSync)}';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            offline ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isSyncing)
            const Padding(
              padding: EdgeInsets.all(8),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: 'Sinkronkan sekarang',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.sync_rounded, size: 20),
              onPressed: () {
                context.read<DashboardCubit>().loadStats();
                context.read<KategoriCubit>().loadKategoris();
                context.read<BeritaCubit>().loadBerita();
                if (context.read<AuthCubit>().isLoggedIn) {
                  context.read<LaporanCubit>().loadLaporans();
                  context.read<BuktiCubit>().loadBukti();
                }
              },
            ),
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 20,
            ),
            onPressed: () => context.read<ThemeCubit>().toggleTheme(),
          ),
        ],
      ),
    );
  }
}
