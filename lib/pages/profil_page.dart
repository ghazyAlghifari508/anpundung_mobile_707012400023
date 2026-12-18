import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/theme_cubit.dart';
import 'bukti_page.dart';
import 'edukasi_darurat_pages.dart';

/// Halaman Profil pengguna, edit nama/password, identitas developer, dan logout.
class ProfilPage extends StatelessWidget {
  final VoidCallback onOpenLogin;

  const ProfilPage({super.key, required this.onOpenLogin});

  Future<void> _showEditProfileDialog(BuildContext context, String currentName) async {
    final nameController = TextEditingController(text: currentName);
    final passController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profil Akun'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password Baru (Opsional)',
                  hintText: 'Kosongkan jika tidak diganti',
                ),
                validator: (v) {
                  if (v != null && v.isNotEmpty && v.length < 6) {
                    return 'Minimal 6 karakter';
                  }
                  return null;
                },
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

    if (confirmed != true || !context.mounted) return;
    final err = await context.read<AuthCubit>().updateProfile(
      name: nameController.text,
      password: passController.text.isEmpty ? null : passController.text,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Profil berhasil diperbarui!'),
        backgroundColor: err != null ? AppTheme.danger : AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final isDark = context.watch<ThemeCubit>().isDark;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: user == null
                  ? Column(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: AppTheme.softTint(context),
                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 36,
                            color: AppTheme.headingColor(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Mode Tamu',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.headingColor(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Masuk untuk mengakses seluruh fitur pelaporan pungli dan bukti.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: onOpenLogin,
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Login / Daftar'),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppTheme.primaryDark,
                          child: Text(
                            user.name.isNotEmpty
                                ? user.name[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.headingColor(context),
                                ),
                              ),
                              Text(
                                user.email,
                                style: TextStyle(
                                  color: AppTheme.subtitleColor(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Chip(
                                label: Text('Role: ${user.role}'),
                                visualDensity: VisualDensity.compact,
                                backgroundColor: AppTheme.softTint(context),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit profil',
                          onPressed: () =>
                              _showEditProfileDialog(context, user.name),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    isDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: AppTheme.primaryBlue,
                  ),
                  title: const Text('Mode Gelap (Dark Mode)'),
                  subtitle: Text(
                    isDark ? 'Tema gelap aktif (tersimpan)' : 'Tema terang aktif',
                  ),
                  value: isDark,
                  onChanged: (_) => context.read<ThemeCubit>().toggleTheme(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppTheme.primaryBlue,
                  ),
                  title: const Text('Galeri Bukti Laporan'),
                  subtitle: const Text('Kelola file foto dan video bukti pungli'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BuktiPage()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.school_outlined,
                    color: AppTheme.primaryBlue,
                  ),
                  title: const Text('Pojok Edukasi Anti-Pungli'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const EdukasiPage()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.emergency_outlined,
                    color: AppTheme.danger,
                  ),
                  title: const Text('Nomor Darurat Bandung'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DaruratPage()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.support_agent_rounded,
                    color: AppTheme.primaryBlue,
                  ),
                  title: const Text('Kontak Admin'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const KontakAdminPage()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Identitas Pengembang (Praktikum PPBL Modul 13)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.headingColor(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Nama  : Ghazy Nabil Alghfari'),
                  const Text('NIM   : 707012400023'),
                  const Text('Kelas : D4SIKC (48-03)'),
                  const Text('Prodi : D4 Sistem Informasi Kota Cerdas'),
                  const Text('Kampus: Universitas Telkom (FIT)'),
                ],
              ),
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.danger,
                side: const BorderSide(color: AppTheme.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () async {
                await context.read<AuthCubit>().logout();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Berhasil keluar akun.')),
                  );
                }
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar Akun (Logout)'),
            ),
          ],
        ],
      ),
    );
  }
}
