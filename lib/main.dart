import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/berita_cubit.dart';
import 'cubits/bukti_cubit.dart';
import 'cubits/dashboard_cubit.dart';
import 'cubits/kategori_cubit.dart';
import 'cubits/laporan_cubit.dart';
import 'pages/main_shell.dart';
import 'services/api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AnpundungApp(apiService: ApiService()));
}

/// Root aplikasi Anpundung yang menyediakan seluruh Cubit dan ApiService.
class AnpundungApp extends StatelessWidget {
  final ApiService apiService;

  const AnpundungApp({super.key, required this.apiService});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: apiService,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(apiService)),
          BlocProvider(create: (_) => DashboardCubit(apiService)),
          BlocProvider(create: (_) => KategoriCubit(apiService)),
          BlocProvider(create: (_) => LaporanCubit(apiService)),
          BlocProvider(create: (_) => BuktiCubit(apiService)),
          BlocProvider(create: (_) => BeritaCubit(apiService)),
        ],
        child: MaterialApp(
          title: 'Anpundung',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(),
          home: const MainShell(),
        ),
      ),
    );
  }
}
