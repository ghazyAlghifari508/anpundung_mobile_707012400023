import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../models/laporan_model.dart';
import '../models/upload_file_data.dart';
import '../widgets/anpundung_widgets.dart';

/// Form Create dan Edit Laporan Pungli lengkap dengan relasi Kategori dan upload file bukti.
class LaporanFormPage extends StatefulWidget {
  final LaporanModel? laporan;

  const LaporanFormPage({super.key, this.laporan});

  @override
  State<LaporanFormPage> createState() => _LaporanFormPageState();
}

class _LaporanFormPageState extends State<LaporanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _tanggalController;
  late final TextEditingController _alamatController;
  late final TextEditingController _deskripsiController;
  late final TextEditingController _buktiDeskController;

  int? _selectedKategoriId;
  UploadFileData? _selectedFile;
  bool _submitting = false;

  bool get _isEdit => widget.laporan != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.laporan;
    final now = DateTime.now();
    final defaultDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    _judulController = TextEditingController(text: existing?.judul ?? '');
    _tanggalController = TextEditingController(
      text: existing?.tanggal.isNotEmpty == true
          ? existing!.tanggal
          : defaultDate,
    );
    _alamatController = TextEditingController(text: existing?.alamat ?? '');
    _deskripsiController = TextEditingController(
      text: existing?.deskripsi ?? '',
    );
    _buktiDeskController = TextEditingController();
    _selectedKategoriId = existing?.idKategori;

    final katCubit = context.read<KategoriCubit>();
    if (katCubit.currentKategoris.isEmpty) {
      katCubit.loadKategoris();
    } else {
      _selectedKategoriId ??= katCubit.currentKategoris.first.id;
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _tanggalController.dispose();
    _alamatController.dispose();
    _deskripsiController.dispose();
    _buktiDeskController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial =
        DateTime.tryParse(_tanggalController.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      _tanggalController.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedKategoriId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kategori laporan terlebih dahulu.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    setState(() => _submitting = true);

    final cubit = context.read<LaporanCubit>();
    final result = _isEdit
        ? await cubit.updateLaporan(
            kodeLaporan: widget.laporan!.kodeLaporan,
            judul: _judulController.text,
            alamat: _alamatController.text,
            deskripsi: _deskripsiController.text,
            tanggal: _tanggalController.text,
            idKategori: _selectedKategoriId,
            buktiFile: _selectedFile,
            buktiDeskripsi: _buktiDeskController.text,
          )
        : await cubit.createLaporan(
            judul: _judulController.text,
            tanggal: _tanggalController.text,
            alamat: _alamatController.text,
            deskripsi: _deskripsiController.text,
            idKategori: _selectedKategoriId!,
            buktiFile: _selectedFile,
            buktiDeskripsi: _buktiDeskController.text,
          );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error!),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEdit
              ? 'Laporan berhasil diperbarui!'
              : 'Laporan pungli berhasil dikirim!',
        ),
        backgroundColor: AppTheme.success,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Laporan Pungli' : 'Buat Laporan Pungli'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _judulController,
                    decoration: const InputDecoration(
                      labelText: 'Judul Laporan',
                      hintText: 'Contoh: Pungli Parkir Liar di Jl. Braga',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Judul laporan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  BlocBuilder<KategoriCubit, KategoriState>(
                    builder: (context, katState) {
                      final kategoris = katState is KategoriLoaded
                          ? katState.kategoris
                          : const [];
                      if (kategoris.isNotEmpty &&
                          (_selectedKategoriId == null ||
                              !kategoris.any(
                                (k) => k.id == _selectedKategoriId,
                              ))) {
                        _selectedKategoriId = kategoris.first.id;
                      }

                      return DropdownButtonFormField<int>(
                        initialValue:
                            kategoris.any((k) => k.id == _selectedKategoriId)
                            ? _selectedKategoriId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Kategori Pelanggaran',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: kategoris
                            .map(
                              (k) => DropdownMenuItem<int>(
                                value: k.id,
                                child: Text(k.namaKategori),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _selectedKategoriId = val),
                        validator: (v) =>
                            v == null ? 'Kategori wajib dipilih' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _tanggalController,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Kejadian (YYYY-MM-DD)',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Tanggal kejadian wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _alamatController,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi / Alamat Kejadian (Bandung)',
                      hintText: 'Contoh: Depan Pasar Baru, Bandung',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Alamat kejadian wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _deskripsiController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Kronologi / Deskripsi Kejadian',
                      hintText:
                          'Jelaskan nominal pungli, ciri pelaku, dan waktu kejadian...',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Deskripsi kronologi wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  UploadPickerSection(
                    label: _isEdit
                        ? 'Tambah File Bukti Baru (Opsional)'
                        : 'Unggah Bukti Foto/Video (Opsional)',
                    selectedFile: _selectedFile,
                    onFileChanged: (file) =>
                        setState(() => _selectedFile = file),
                    onValidationError: (msg) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          backgroundColor: AppTheme.danger,
                        ),
                      );
                    },
                  ),
                  if (_selectedFile != null) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _buktiDeskController,
                      decoration: const InputDecoration(
                        labelText: 'Keterangan Bukti (Opsional)',
                        prefixIcon: Icon(Icons.description_outlined),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      _submitting
                          ? 'Menyimpan...'
                          : (_isEdit ? 'Simpan Perubahan' : 'Kirim Laporan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
