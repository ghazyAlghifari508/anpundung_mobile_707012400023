import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/berita_cubit.dart';
import 'cubits/bukti_cubit.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/dashboard_cubit.dart';
import 'cubits/kategori_cubit.dart';
import 'cubits/laporan_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'pages/main_shell.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = LocalDb.instance;
  final savedTheme = await ThemeCubit.loadSavedTheme(db);

  runApp(
    AnpundungApp(
      apiService: ApiService(db: db),
      db: db,
      initialTheme: savedTheme,
    ),
  );
}

/// Root aplikasi Anpundung yang menyediakan seluruh Cubit, SQLite cache, tema, dan auto-sync.
class AnpundungApp extends StatelessWidget {
  final ApiService apiService;
  final LocalDb db;
  final ThemeMode initialTheme;

  const AnpundungApp({
    super.key,
    required this.apiService,
    required this.db,
    required this.initialTheme,
  });

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: apiService,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit(db, initialTheme)),
          BlocProvider(create: (_) => ConnectivityCubit()..startMonitoring()),
          BlocProvider(create: (_) => AuthCubit(apiService)),
          BlocProvider(create: (_) => DashboardCubit(apiService, db)),
          BlocProvider(create: (_) => KategoriCubit(apiService, db)),
          BlocProvider(create: (_) => LaporanCubit(apiService, db)),
          BlocProvider(create: (_) => BuktiCubit(apiService, db)),
          BlocProvider(create: (_) => BeritaCubit(apiService, db)),
        ],
        child: BlocListener<ConnectivityCubit, bool>(
          listenWhen: (previous, current) => previous != current,
          listener: (context, isOnline) {
            if (isOnline) {
              context.read<AuthCubit>().checkSession();
              context.read<DashboardCubit>().loadStats();
              context.read<KategoriCubit>().loadKategoris();
              context.read<BeritaCubit>().loadBerita();
              if (context.read<AuthCubit>().isLoggedIn) {
                context.read<LaporanCubit>().loadLaporans();
                context.read<BuktiCubit>().loadBukti();
              }
              messengerKey.currentState
                ?..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Koneksi kembali, data Anpundung disinkronkan.'),
                    backgroundColor: AppTheme.success,
                  ),
                );
            } else {
              messengerKey.currentState
                ?..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Anda sedang offline, menampilkan data tersimpan SQLite.',
                    ),
                    backgroundColor: AppTheme.danger,
                  ),
                );
            }
          },
          child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return MaterialApp(
                title: 'Anpundung',
                debugShowCheckedModeBanner: false,
                scaffoldMessengerKey: messengerKey,
                theme: AppTheme.buildTheme(),
                darkTheme: AppTheme.buildDarkTheme(),
                themeMode: themeMode,
                home: const MainShell(),
              );
            },
          ),
        ),
      ),
    );
  }
}
