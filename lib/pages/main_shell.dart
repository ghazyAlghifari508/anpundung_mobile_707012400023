import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/berita_cubit.dart';
import '../cubits/bukti_cubit.dart';
import '../cubits/dashboard_cubit.dart';
import '../cubits/kategori_cubit.dart';
import '../cubits/laporan_cubit.dart';
import 'auth_pages.dart';
import 'beranda_page.dart';
import 'berita_page.dart';
import 'kategori_page.dart';
import 'laporan_form_page.dart';
import 'laporan_page.dart';
import 'profil_page.dart';

/// Kerangka navigasi utama dengan 5 tab dan sinkronisasi state Cubit saat login/logout.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<AuthCubit>().checkSession();
      context.read<DashboardCubit>().loadStats();
      context.read<BeritaCubit>().loadBerita();
      context.read<KategoriCubit>().loadKategoris();
    });
  }

  Future<void> _openLogin() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (ok == true && mounted) {
      _refreshAllData();
    }
  }

  Future<void> _openCreateReport() async {
    if (!context.read<AuthCubit>().isLoggedIn) {
      await _openLogin();
      return;
    }
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LaporanFormPage()),
    );
    if (created == true && mounted) {
      _refreshAllData();
    }
  }

  void _refreshAllData() {
    context.read<DashboardCubit>().loadStats();
    context.read<KategoriCubit>().loadKategoris();
    context.read<BeritaCubit>().loadBerita();
      if (context.read<AuthCubit>().isLoggedIn) {
      context.read<LaporanCubit>().loadLaporans();
      context.read<BuktiCubit>().loadBukti();
    } else {
      context.read<LaporanCubit>().clear();
      context.read<BuktiCubit>().clear();
    }
  }

  void _filterLaporanByKategori(int kategoriId) {
    setState(() => _selectedIndex = 1);
    context.read<LaporanCubit>().loadLaporans(idKategori: kategoriId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated || state is AuthGuest) {
          _refreshAllData();
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            BerandaPage(
              onSwitchTab: (idx) => setState(() => _selectedIndex = idx),
              onOpenLogin: _openLogin,
              onCreateReport: _openCreateReport,
            ),
            LaporanPage(onOpenLogin: _openLogin),
            KategoriPage(
              onSelectKategoriForLaporan: _filterLaporanByKategori,
              onOpenLogin: _openLogin,
            ),
            const BeritaPage(),
            ProfilPage(onOpenLogin: _openLogin),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (idx) {
            setState(() => _selectedIndex = idx);
            if (idx == 1 && context.read<AuthCubit>().isLoggedIn) {
              context.read<LaporanCubit>().loadLaporans();
            } else if (idx == 2) {
              context.read<KategoriCubit>().loadKategoris();
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Icon(Icons.category_outlined),
              selectedIcon: Icon(Icons.category_rounded),
              label: 'Kategori',
            ),
            NavigationDestination(
              icon: Icon(Icons.newspaper_outlined),
              selectedIcon: Icon(Icons.newspaper_rounded),
              label: 'Berita',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
