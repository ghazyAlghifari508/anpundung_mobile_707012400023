import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/dashboard_cubit.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../models/laporan_model.dart';
import '../widgets/anpundung_widgets.dart';
import '../widgets/laporan_card.dart';
import '../widgets/sync_status_bar.dart';
import 'laporan_detail_page.dart';
import 'laporan_form_page.dart';

/// Halaman Data 1: Daftar & CRUD Laporan Pungli dengan filter Kategori & pencarian.
class LaporanPage extends StatefulWidget {
  final VoidCallback onOpenLogin;

  const LaporanPage({super.key, required this.onOpenLogin});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([LaporanModel? existing]) async {
    final authCubit = context.read<AuthCubit>();
    if (!authCubit.isLoggedIn) {
      widget.onOpenLogin();
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LaporanFormPage(laporan: existing)),
    );
    if (saved == true && mounted) {
      context.read<KategoriCubit>().loadKategoris();
      context.read<DashboardCubit>().loadStats();
    }
  }

  Future<void> _deleteLaporan(LaporanModel laporan) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Hapus Laporan?',
      message:
          'Laporan "${laporan.judul}" beserta lampiran terkait akan dihapus permanen.',
    );
    if (!confirmed || !mounted) return;

    final err = await context.read<LaporanCubit>().deleteLaporan(
      laporan.kodeLaporan,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppTheme.danger),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil dihapus.'),
          backgroundColor: AppTheme.success,
        ),
      );
      context.read<KategoriCubit>().loadKategoris();
      context.read<DashboardCubit>().loadStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    final kategoriState = context.watch<KategoriCubit>().state;
    final kategoris = kategoriState is KategoriLoaded
        ? kategoriState.kategoris
        : const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Pungli'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              context.read<LaporanCubit>().loadLaporans();
              context.read<KategoriCubit>().loadKategoris();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_moderator_rounded),
        label: const Text('Lapor Pungli'),
      ),
      body: Column(
        children: [
          const SyncStatusBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari judul, lokasi, atau kronologi...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          context.read<LaporanCubit>().loadLaporans(query: '');
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {});
                context.read<LaporanCubit>().loadLaporans(query: value);
              },
            ),
          ),
          if (kategoris.isNotEmpty)
            SizedBox(
              height: 46,
              child: BlocBuilder<LaporanCubit, LaporanState>(
                builder: (context, lapState) {
                  final activeCat = lapState is LaporanLoaded
                      ? lapState.selectedKategoriId
                      : context.read<LaporanCubit>().activeKategoriId;

                  return ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('Semua'),
                          selected: activeCat == null,
                          onSelected: (_) => context
                              .read<LaporanCubit>()
                              .loadLaporans(clearKategori: true),
                        ),
                      ),
                      ...kategoris.map(
                        (kat) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(kat.namaKategori),
                            selected: activeCat == kat.id,
                            onSelected: (_) => context
                                .read<LaporanCubit>()
                                .loadLaporans(idKategori: kat.id),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          Expanded(
            child: BlocBuilder<LaporanCubit, LaporanState>(
              builder: (context, state) {
                if (state is LaporanInitial) {
                  return const SizedBox.shrink();
                }
                if (state is LaporanLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is LaporanError) {
                  return StateMessageCard(
                    icon: state.requiresAuth
                        ? Icons.lock_outline_rounded
                        : Icons.cloud_off_rounded,
                    title: state.requiresAuth
                        ? 'Login Diperlukan'
                        : 'Gagal Memuat Laporan',
                    message: state.message,
                    actionLabel: state.requiresAuth ? 'Login Sekarang' : 'Ulangi',
                    onAction: state.requiresAuth
                        ? widget.onOpenLogin
                        : () => context.read<LaporanCubit>().loadLaporans(),
                  );
                }

                if (state is LaporanLoaded) {
                  if (state.laporans.isEmpty) {
                    return StateMessageCard(
                      icon: Icons.assignment_outlined,
                      title: 'Belum Ada Laporan',
                      message:
                          'Anda belum memiliki laporan pada filter ini. Ketuk "Lapor Pungli" untuk membuat laporan baru.',
                      actionLabel: 'Reset Filter',
                      onAction: () {
                        _searchController.clear();
                        context.read<LaporanCubit>().loadLaporans(
                          clearKategori: true,
                          query: '',
                        );
                      },
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () =>
                        context.read<LaporanCubit>().loadLaporans(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: state.laporans.length,
                      itemBuilder: (context, index) {
                        final item = state.laporans[index];
                        return LaporanCard(
                          laporan: item,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  LaporanDetailPage(initialLaporan: item),
                            ),
                          ),
                          onEdit: item.canEdit ? () => _openForm(item) : null,
                          onDelete: () => _deleteLaporan(item),
                        );
                      },
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
