import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/bukti_cubit.dart';
import '../cubits/dashboard_cubit.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../models/bukti_model.dart';
import '../models/laporan_model.dart';
import '../models/upload_file_data.dart';
import '../widgets/anpundung_widgets.dart';
import 'laporan_form_page.dart';

/// Halaman detail satu laporan lengkap dengan daftar bukti lampiran & aksi upload bukti baru.
class LaporanDetailPage extends StatefulWidget {
  final LaporanModel initialLaporan;

  const LaporanDetailPage({super.key, required this.initialLaporan});

  @override
  State<LaporanDetailPage> createState() => _LaporanDetailPageState();
}

class _LaporanDetailPageState extends State<LaporanDetailPage> {
  late LaporanModel _laporan;
  UploadFileData? _pendingUpload;
  final _buktiNoteController = TextEditingController();
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _laporan = widget.initialLaporan;
  }

  @override
  void dispose() {
    _buktiNoteController.dispose();
    super.dispose();
  }

  Future<void> _uploadNewBukti() async {
    if (_pendingUpload == null) return;
    setState(() => _uploading = true);

    final res = await context.read<LaporanCubit>().uploadBuktiToLaporan(
      kodeLaporan: _laporan.kodeLaporan,
      file: _pendingUpload!,
      deskripsi: _buktiNoteController.text,
    );

    if (!mounted) return;
    setState(() => _uploading = false);

    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error!), backgroundColor: AppTheme.danger),
      );
      return;
    }

    setState(() {
      if (res.laporan != null) _laporan = res.laporan!;
      _pendingUpload = null;
      _buktiNoteController.clear();
    });
    context.read<BuktiCubit>().loadBukti();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bukti berhasil diunggah ke laporan!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  Future<void> _deleteBukti(BuktiModel bukti) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Hapus Bukti?',
      message: 'Lampiran bukti #${bukti.kodeBukti} akan dihapus dari server.',
    );
    if (!confirmed || !mounted) return;

    final res = await context.read<LaporanCubit>().deleteBuktiFromLaporan(
      kodeLaporan: _laporan.kodeLaporan,
      kodeBukti: bukti.kodeBukti,
    );
    if (!mounted) return;
    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error!), backgroundColor: AppTheme.danger),
      );
    } else if (res.laporan != null) {
      setState(() => _laporan = res.laporan!);
      context.read<BuktiCubit>().loadBukti();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bukti berhasil dihapus.'),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }

  Future<void> _editLaporan() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LaporanFormPage(laporan: _laporan)),
    );
    if (updated == true && mounted) {
      final list = context.read<LaporanCubit>().currentLaporans;
      final refreshed = list
          .where((e) => e.kodeLaporan == _laporan.kodeLaporan)
          .firstOrNull;
      if (refreshed != null) {
        setState(() => _laporan = refreshed);
      }
      context.read<KategoriCubit>().loadKategoris();
      context.read<DashboardCubit>().loadStats();
    }
  }

  Future<void> _deleteLaporan() async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Hapus Laporan?',
      message: 'Yakin ingin menghapus laporan "${_laporan.judul}"?',
    );
    if (!confirmed || !mounted) return;

    final err = await context.read<LaporanCubit>().deleteLaporan(
      _laporan.kodeLaporan,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppTheme.danger),
      );
    } else {
      context.read<KategoriCubit>().loadKategoris();
      context.read<DashboardCubit>().loadStats();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil dihapus.'),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.statusStyle(_laporan.statusTindakan);

    return Scaffold(
      appBar: AppBar(
        title: Text('Laporan #${_laporan.kodeLaporan}'),
        actions: [
          if (_laporan.canEdit)
            IconButton(
              tooltip: 'Edit laporan',
              onPressed: _editLaporan,
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            tooltip: 'Hapus laporan',
            onPressed: _deleteLaporan,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final updated = await context
              .read<LaporanCubit>()
              .loadLaporanDetail(_laporan.kodeLaporan);
          if (updated != null && mounted) {
            setState(() => _laporan = updated);
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: style.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: style.color.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(style.icon, color: style.color, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status Tindakan',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      Text(
                        _laporan.statusTindakan,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: style.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  backgroundColor: Colors.white,
                  label: Text(
                    _laporan.namaKategori,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    Text(
                      _laporan.judul,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.calendar_today_rounded,
                      label: 'Tanggal',
                      value: _laporan.tanggal,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'Lokasi',
                      value: _laporan.alamat,
                    ),
                    const Divider(height: 24),
                    Text(
                      'Kronologi Kejadian',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _laporan.deskripsi,
                      style: TextStyle(
                        color: AppTheme.subtitleColor(context),
                        height: 1.5,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bukti Lampiran (${_laporan.buktiList.length})',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headingColor(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_laporan.buktiList.isEmpty)
                    Text(
                      'Belum ada bukti yang dilampirkan pada laporan ini.',
                      style: TextStyle(color: AppTheme.subtitleColor(context)),
                    )
                  else
                    ..._laporan.buktiList.map(
                      (b) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: (b.isImage && b.resolvedFileUrl != null)
                                  ? () => showImagePreviewDialog(
                                      context,
                                      imageUrl: b.resolvedFileUrl!,
                                      title: 'Bukti #${b.kodeBukti}',
                                    )
                                  : null,
                              child: (b.isImage && b.resolvedFileUrl != null)
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        b.resolvedFileUrl!,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const SizedBox(
                                                  width: 56,
                                                  height: 56,
                                                  child: Icon(
                                                    Icons.broken_image_outlined,
                                                  ),
                                                ),
                                      ),
                                    )
                                  : Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: AppTheme.softBlue,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.videocam_rounded),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${b.jenis} #${b.kodeBukti}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (b.deskripsi != null &&
                                      b.deskripsi!.isNotEmpty)
                                      Text(
                                        b.deskripsi!,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.subtitleColor(context),
                                        ),
                                      ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus bukti',
                              onPressed: () => _deleteBukti(b),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppTheme.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(height: 24),
                  UploadPickerSection(
                    label: 'Unggah Bukti Tambahan (Multipart)',
                    selectedFile: _pendingUpload,
                    onFileChanged: (file) =>
                        setState(() => _pendingUpload = file),
                    onValidationError: (msg) => ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(msg))),
                  ),
                  if (_pendingUpload != null) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _buktiNoteController,
                      decoration: const InputDecoration(
                        labelText: 'Keterangan Bukti Tambahan',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _uploading ? null : _uploadNewBukti,
                      icon: const Icon(Icons.cloud_upload_rounded),
                      label: Text(_uploading ? 'Mengunggah...' : 'Upload Bukti'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryBlue),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
        Expanded(child: Text(value)),
      ],
    );
  }
}
