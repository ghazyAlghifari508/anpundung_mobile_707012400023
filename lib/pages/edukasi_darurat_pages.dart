import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../services/api_service.dart';

/// Halaman Pojok Edukasi anti-pungli bagi masyarakat Kota Bandung.
class EdukasiPage extends StatefulWidget {
  const EdukasiPage({super.key});

  @override
  State<EdukasiPage> createState() => _EdukasiPageState();
}

class _EdukasiPageState extends State<EdukasiPage> {
  String _selectedCategory = 'Semua';

  static const _materials = [
    (
      title: 'Apa itu Pungli?',
      category: 'Definisi',
      desc:
          'Pungutan Liar (Pungli) adalah pengenaan biaya yang tidak sah secara hukum oleh oknum pada layanan publik atau ruang umum.',
    ),
    (
      title: 'Pasal 368 KUHP & Sanksi',
      category: 'Hukum',
      desc:
          'Pelaku pemerasan atau pungli dapat dijerat Pasal 368 KUHP dengan ancaman pidana penjara paling lama 9 tahun.',
    ),
    (
      title: 'Jenis Pungli yang Sering Terjadi',
      category: 'Jenis',
      desc:
          '1. Parkir liar tanpa karcis resmi Dishub\n2. Pengurusan dokumen kependudukan/perizinan\n3. Pungutan berkedok sumbangan paksa.',
    ),
    (
      title: 'Cara Aman Melaporkan Pungli',
      category: 'Tips',
      desc:
          'Catat lokasi, waktu, nominal yang diminta, rekam bukti foto/video bila aman, dan kirim laporan melalui Anpundung.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    const categories = ['Semua', 'Definisi', 'Hukum', 'Jenis', 'Tips'];
    final items = _selectedCategory == 'Semua'
        ? _materials
        : _materials.where((m) => m.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Pojok Edukasi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppTheme.headerGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kenali, Tolak, dan Laporkan Pungli!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Edukasi warga Bandung agar berani menolak segala bentuk pungutan liar.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: categories
                .map(
                  (c) => ChoiceChip(
                    label: Text(c),
                    selected: _selectedCategory == c,
                    onSelected: (_) => setState(() => _selectedCategory = c),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (m) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Chip(
                      label: Text(
                        m.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: AppTheme.softBlue,
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.headingColor(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.desc,
                      style: TextStyle(
                        color: AppTheme.subtitleColor(context),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Halaman Nomor Darurat pengaduan resmi kepolisian dan Satgas Saber Pungli.
class DaruratPage extends StatelessWidget {
  const DaruratPage({super.key});

  static const _contacts = [
    (name: 'Polda Jawa Barat', phone: '110', desc: 'Layanan darurat kepolisian'),
    (
      name: 'Satgas Saber Pungli Bandung',
      phone: '(022) 2030-0111',
      desc: 'Satuan Tugas Pemberantasan Pungli',
    ),
    (
      name: 'Ditreskrimsus Polda Jabar',
      phone: '(022) 520-8214',
      desc: 'Tindak Pidana Khusus & Korupsi',
    ),
    (
      name: 'KPK Call Center',
      phone: '157',
      desc: 'Pengaduan tindak pidana korupsi',
    ),
    (
      name: 'LPSK Perlindungan Saksi',
      phone: '(021) 391-8181',
      desc: 'Perlindungan saksi dan pelapor',
    ),
  ];

  Future<void> _dialPhone(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);
    final launched = await launchUrl(uri);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Silakan hubungi nomor: $phone')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nomor Darurat')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.danger,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Icon(Icons.emergency_share_rounded, color: Colors.white, size: 36),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Butuh Bantuan Mendesak?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Hubungi kanal resmi jika mengalami pemerasan atau ancaman.',
                        style: TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ..._contacts.map(
            (c) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(Icons.phone_in_talk_rounded, color: AppTheme.danger),
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${c.phone}\n${c.desc}'),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Telepon',
                  onPressed: () => _dialPhone(context, c.phone),
                  icon: const Icon(Icons.call_rounded, color: AppTheme.primaryBlue),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Halaman Kontak Admin untuk mengirim pertanyaan atau masukan ke POST /api/kontak.
class KontakAdminPage extends StatefulWidget {
  const KontakAdminPage({super.key});

  @override
  State<KontakAdminPage> createState() => _KontakAdminPageState();
}

class _KontakAdminPageState extends State<KontakAdminPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthCubit>().currentUser;
    if (user != null) {
      _namaController.text = user.name;
      _emailController.text = user.email;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);

    try {
      await context.read<ApiService>().sendKontak(
        nama: _namaController.text,
        email: _emailController.text,
        subject: _subjectController.text,
        message: _messageController.text,
      );
      if (!mounted) return;
      _subjectController.clear();
      _messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesan berhasil dikirim ke Admin Anpundung!'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTheme.danger),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kontak Admin')),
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
                  Text(
                    'Hubungi Tim Anpundung',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headingColor(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _namaController,
                    decoration: const InputDecoration(labelText: 'Nama Anda'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Email tidak valid'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _subjectController,
                    decoration: const InputDecoration(labelText: 'Subjek'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Pesan / Pertanyaan',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: _sending ? null : _submit,
                    icon: const Icon(Icons.send_rounded),
                    label: Text(_sending ? 'Mengirim...' : 'Kirim Pesan'),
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
