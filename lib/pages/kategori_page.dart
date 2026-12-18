import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/kategori_cubit.dart';
import '../models/kategori_model.dart';
import '../widgets/anpundung_widgets.dart';

/// Halaman Data 2 (Berelasi ke Laporan): Manajemen & CRUD Kategori Pelaporan Pungli.
class KategoriPage extends StatelessWidget {
  final ValueChanged<int> onSelectKategoriForLaporan;
  final VoidCallback onOpenLogin;

  const KategoriPage({
    super.key,
    required this.onSelectKategoriForLaporan,
    required this.onOpenLogin,
  });

  Future<void> _showFormDialog(
    BuildContext context, [
    KategoriModel? existing,
  ]) async {
    if (!context.read<AuthCubit>().isLoggedIn) {
      onOpenLogin();
      return;
    }

    final namaController = TextEditingController(
      text: existing?.namaKategori ?? '',
    );
    final deskController = TextEditingController(
      text: existing?.deskripsi ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Kategori' : 'Edit Kategori'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  hintText: 'Misal: Pungli Perizinan',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama kategori wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: deskController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (Opsional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved != true || !context.mounted) return;

    final cubit = context.read<KategoriCubit>();
    final err = existing == null
        ? await cubit.createKategori(
            namaKategori: namaController.text,
            deskripsi: deskController.text,
          )
        : await cubit.updateKategori(
            id: existing.id,
            namaKategori: namaController.text,
            deskripsi: deskController.text,
          );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ??
              (existing == null
                  ? 'Kategori berhasil ditambahkan.'
                  : 'Kategori berhasil diperbarui.'),
        ),
        backgroundColor: err != null ? AppTheme.danger : AppTheme.success,
      ),
    );
  }

  Future<void> _deleteKategori(
    BuildContext context,
    KategoriModel kategori,
  ) async {
    if (!context.read<AuthCubit>().isLoggedIn) {
      onOpenLogin();
      return;
    }

    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Hapus Kategori?',
      message:
          'Kategori "${kategori.namaKategori}" akan dihapus. Kategori yang masih memiliki laporan akan ditolak server.',
    );
    if (!confirmed || !context.mounted) return;

    final err = await context.read<KategoriCubit>().deleteKategori(kategori.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Kategori berhasil dihapus.'),
        backgroundColor: err != null ? AppTheme.danger : AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthCubit>().isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori Pungli'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => context.read<KategoriCubit>().loadKategoris(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () => _showFormDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kategori'),
      ),
      body: BlocBuilder<KategoriCubit, KategoriState>(
        builder: (context, state) {
          if (state is KategoriLoading || state is KategoriInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is KategoriError) {
            return StateMessageCard(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal Memuat Kategori',
              message: state.message,
              actionLabel: 'Coba Lagi',
              onAction: () => context.read<KategoriCubit>().loadKategoris(),
            );
          }
          if (state is KategoriLoaded) {
            if (state.kategoris.isEmpty) {
              return StateMessageCard(
                icon: Icons.category_outlined,
                title: 'Kategori Kosong',
                message: 'Belum ada kategori pelaporan yang terdaftar.',
                actionLabel: 'Tambah Kategori',
                onAction: () => _showFormDialog(context),
              );
            }

            return RefreshIndicator(
              onRefresh: () => context.read<KategoriCubit>().loadKategoris(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.softTint(context),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.link_rounded,
                          color: AppTheme.headingColor(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ketuk kartu kategori untuk menyaring laporan pungli terkait kategori tersebut.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.headingColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...state.kategoris.map(
                    (kat) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        onTap: () => onSelectKategoriForLaporan(kat.id),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.softTint(context),
                          child: Icon(
                            Icons.folder_special_rounded,
                            color: AppTheme.headingColor(context),
                          ),
                        ),
                        title: Text(
                          kat.namaKategori,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.headingColor(context),
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (kat.deskripsi != null &&
                                kat.deskripsi!.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(kat.deskripsi!),
                              ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${kat.laporanCount} Laporan Terkait',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        trailing: isLoggedIn
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Edit kategori',
                                    onPressed: () =>
                                        _showFormDialog(context, kat),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus kategori',
                                    onPressed: () =>
                                        _deleteKategori(context, kat),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppTheme.danger,
                                    ),
                                  ),
                                ],
                              )
                            : const Icon(Icons.chevron_right_rounded),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
