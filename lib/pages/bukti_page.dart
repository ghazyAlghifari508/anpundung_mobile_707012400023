import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/bukti_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../models/bukti_model.dart';
import '../models/upload_file_data.dart';
import '../widgets/anpundung_widgets.dart';
import 'auth_pages.dart';

/// Halaman Galeri Bukti yang menampilkan seluruh lampiran terupload & relasi laporannya.
class BuktiPage extends StatefulWidget {
  const BuktiPage({super.key});

  @override
  State<BuktiPage> createState() => _BuktiPageState();
}

class _BuktiPageState extends State<BuktiPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<BuktiCubit>().loadBukti();
      context.read<LaporanCubit>().loadLaporans();
    });
  }

  Future<void> _showUploadSheet() async {
    final laporans = context.read<LaporanCubit>().currentLaporans;
    if (laporans.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Buat laporan terlebih dahulu sebelum mengunggah bukti.',
          ),
        ),
      );
      return;
    }

    int selectedLaporanId = laporans.first.kodeLaporan;
    UploadFileData? pickedFile;
    final noteController = TextEditingController();
    bool uploading = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Unggah Bukti Laporan',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.headingColor(context),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: selectedLaporanId,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Laporan Terkait',
                  ),
                  items: laporans
                      .map(
                        (l) => DropdownMenuItem(
                          value: l.kodeLaporan,
                          child: Text(
                            '#${l.kodeLaporan} - ${l.judul}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => selectedLaporanId = v);
                  },
                ),
                const SizedBox(height: 12),
                UploadPickerSection(
                  label: 'File Bukti',
                  selectedFile: pickedFile,
                  onFileChanged: (f) => setSheetState(() => pickedFile = f),
                  onValidationError: (msg) => ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(msg))),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan Bukti (Opsional)',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: (uploading || pickedFile == null)
                      ? null
                      : () async {
                          setSheetState(() => uploading = true);
                          final err = await context
                              .read<BuktiCubit>()
                              .uploadBukti(
                                kodeLaporan: selectedLaporanId,
                                file: pickedFile!,
                                deskripsi: noteController.text,
                              );
                          if (!mounted || !ctx.mounted) return;
                          setSheetState(() => uploading = false);
                          if (err != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(err),
                                backgroundColor: AppTheme.danger,
                              ),
                            );
                          } else {
                            context.read<LaporanCubit>().loadLaporans();
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Bukti berhasil diunggah!'),
                                backgroundColor: AppTheme.success,
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.cloud_upload_rounded),
                  label: Text(uploading ? 'Mengunggah...' : 'Upload Sekarang'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteBukti(BuktiModel bukti) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Hapus Bukti?',
      message: 'Bukti #${bukti.kodeBukti} akan dihapus permanen.',
    );
    if (!confirmed || !mounted) return;

    final err = await context.read<BuktiCubit>().deleteBukti(bukti.kodeBukti);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppTheme.danger),
      );
    } else {
      context.read<LaporanCubit>().loadLaporans();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bukti berhasil dihapus.'),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Galeri Bukti Laporan')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: _showUploadSheet,
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Upload Bukti'),
      ),
      body: BlocBuilder<BuktiCubit, BuktiState>(
        builder: (context, state) {
          if (state is BuktiLoading || state is BuktiInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is BuktiError) {
            return StateMessageCard(
              icon: state.requiresAuth
                  ? Icons.lock_outline_rounded
                  : Icons.cloud_off_rounded,
              title: state.requiresAuth
                  ? 'Login Diperlukan'
                  : 'Gagal Memuat Bukti',
              message: state.message,
              actionLabel: state.requiresAuth ? 'Login Sekarang' : 'Coba Lagi',
              onAction: state.requiresAuth
                  ? () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      );
                      if (ok == true && context.mounted) {
                        context.read<BuktiCubit>().loadBukti();
                        context.read<LaporanCubit>().loadLaporans();
                      }
                    }
                  : () => context.read<BuktiCubit>().loadBukti(),
            );
          }
          if (state is BuktiLoaded) {
            if (state.buktiList.isEmpty) {
              return StateMessageCard(
                icon: Icons.photo_library_outlined,
                title: 'Belum Ada Bukti Terunggah',
                message: 'Unggah bukti foto atau video untuk memperkuat laporan.',
                actionLabel: 'Muat Ulang',
                onAction: () => context.read<BuktiCubit>().loadBukti(),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: state.buktiList.length,
              itemBuilder: (context, index) {
                final item = state.buktiList[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    onTap: (item.isImage && item.resolvedFileUrl != null)
                        ? () => showImagePreviewDialog(
                            context,
                            imageUrl: item.resolvedFileUrl!,
                            title: 'Bukti #${item.kodeBukti}',
                          )
                        : null,
                    leading: (item.isImage && item.resolvedFileUrl != null)
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              item.resolvedFileUrl!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                          )
                        : const CircleAvatar(child: Icon(Icons.videocam_rounded)),
                    title: Text(
                      item.laporanJudul ?? 'Laporan #${item.kodeLaporan}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item.jenis}${item.deskripsi != null && item.deskripsi!.isNotEmpty ? ' • ${item.deskripsi}' : ''}',
                    ),
                    trailing: IconButton(
                      onPressed: () => _deleteBukti(item),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.danger,
                      ),
                    ),
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
