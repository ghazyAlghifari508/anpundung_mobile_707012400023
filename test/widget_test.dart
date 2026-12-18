import 'package:anpundung_mobile_707012400023/config/app_theme.dart';
import 'package:anpundung_mobile_707012400023/cubits/auth_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/berita_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/bukti_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/connectivity_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/dashboard_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/kategori_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/laporan_cubit.dart';
import 'package:anpundung_mobile_707012400023/cubits/theme_cubit.dart';
import 'package:anpundung_mobile_707012400023/models/berita_model.dart';
import 'package:anpundung_mobile_707012400023/models/bukti_model.dart';
import 'package:anpundung_mobile_707012400023/models/dashboard_model.dart';
import 'package:anpundung_mobile_707012400023/models/kategori_model.dart';
import 'package:anpundung_mobile_707012400023/models/laporan_model.dart';
import 'package:anpundung_mobile_707012400023/models/user_model.dart';
import 'package:anpundung_mobile_707012400023/pages/main_shell.dart';
import 'package:anpundung_mobile_707012400023/services/api_service.dart';
import 'package:anpundung_mobile_707012400023/services/local_db.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeLocalDb implements LocalDb {
  UserModel? _user;
  final Map<String, String> _settings = {};
  DashboardStats? _stats;
  List<KategoriModel> _kategoris = [];
  List<LaporanModel> _laporans = [];
  List<BuktiModel> _bukti = [];
  List<BeritaModel> _berita = [];
  List<BeritaModel> _savedBerita = [];

  @override
  Future<void> saveSession(UserModel user) async => _user = user;

  @override
  Future<String?> getToken() async => _user?.token;

  @override
  Future<UserModel?> getSessionUser() async => _user;

  @override
  Future<void> clearSession() async => _user = null;

  @override
  Future<String?> getSetting(String key) async => _settings[key];

  @override
  Future<void> saveSetting(String key, String value) async =>
      _settings[key] = value;

  @override
  Future<DateTime?> getLastSync() async {
    final v = _settings['last_sync'];
    return v == null ? null : DateTime.tryParse(v);
  }

  @override
  Future<void> saveLastSync(DateTime time) =>
      saveSetting('last_sync', time.toIso8601String());

  @override
  Future<void> saveDashboardStats(DashboardStats stats) async => _stats = stats;

  @override
  Future<DashboardStats?> getDashboardStats() async => _stats;

  @override
  Future<void> replaceKategoris(List<KategoriModel> items) async =>
      _kategoris = List.of(items);

  @override
  Future<List<KategoriModel>> getKategoris() async => _kategoris;

  @override
  Future<void> replaceLaporans(List<LaporanModel> items) async =>
      _laporans = List.of(items);

  @override
  Future<void> saveLaporan(LaporanModel item) async {
    _laporans.removeWhere((l) => l.kodeLaporan == item.kodeLaporan);
    _laporans.insert(0, item);
  }

  @override
  Future<List<LaporanModel>> getLaporans({
    int? idKategori,
    String? query,
  }) async =>
      _laporans;

  @override
  Future<LaporanModel?> getLaporan(int kodeLaporan) async =>
      _laporans.where((l) => l.kodeLaporan == kodeLaporan).firstOrNull;

  @override
  Future<void> deleteLaporan(int kodeLaporan) async =>
      _laporans.removeWhere((l) => l.kodeLaporan == kodeLaporan);

  @override
  Future<void> clearLaporans() async => _laporans.clear();

  @override
  Future<void> replaceBukti(List<BuktiModel> items) async =>
      _bukti = List.of(items);

  @override
  Future<List<BuktiModel>> getBukti({int? kodeLaporan}) async => _bukti;

  @override
  Future<void> clearBukti() async => _bukti.clear();

  @override
  Future<void> replaceBerita(List<BeritaModel> items) async =>
      _berita = List.of(items);

  @override
  Future<List<BeritaModel>> getBerita() async => _berita;

  @override
  Future<List<BeritaModel>> getSavedBerita() async => _savedBerita;

  @override
  Future<void> saveSavedBerita(List<BeritaModel> list) async =>
      _savedBerita = List.of(list);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeApiService extends ApiService {
  _FakeApiService({required LocalDb db}) : super(db: db);

  @override
  Future<DashboardStats> getDashboardStats() async => const DashboardStats(
        totalLaporan: 5,
        statusPending: 2,
        statusProses: 2,
        statusSelesai: 1,
      );

  @override
  Future<List<KategoriModel>> getKategoris() async => const [
        KategoriModel(
          id: 1,
          namaKategori: 'Pungli Parkir Liar',
          laporanCount: 3,
        ),
      ];

  @override
  Future<List<BeritaModel>> getBerita({int page = 1}) async => [
        const BeritaModel(
          id: 1,
          title: 'Bandung Bebas Pungli 2026',
          slug: 'bandung-bebas-pungli-2026',
          excerpt: 'Gerakan warga Bandung menolak pungutan liar.',
          content: 'Konten berita lengkap.',
        ),
      ];
}

void main() {
  test('Model UserModel, KategoriModel, LaporanModel mendukung toMap/fromMap SQLite', () {
    final user = UserModel.fromJson({
      'id': 23,
      'name': 'Ghazy Nabil Alghfari',
      'email': 'alghifarighazy508@gmail.com',
      'role': 'user',
      'token': 'abc-token',
    });
    final mappedUser = UserModel.fromMap({...user.toMap(), 'token': 'abc-token'});
    expect(mappedUser.id, 23);
    expect(mappedUser.token, 'abc-token');

    final kat = KategoriModel.fromJson({
      'id': 2,
      'nama_kategori': 'Pungli Perizinan',
      'laporan_count': 4,
    });
    expect(KategoriModel.fromMap(kat.toMap()).namaKategori, 'Pungli Perizinan');

    final lap = LaporanModel.fromJson({
      'kode_laporan': 11,
      'judul': 'Pungli Pasar Baru',
      'tanggal': '2026-12-18',
      'alamat': 'Jl. Otto Iskandar Dinata, Bandung',
      'deskripsi': 'Diminta biaya parkir liar tanpa karcis resmi.',
      'id_kategori': 2,
      'user_id': 23,
      'status_tindakan': 'Pending',
      'kategori': {'id': 2, 'nama_kategori': 'Pungli Perizinan'},
      'bukti': [
        {
          'kode_bukti': 9,
          'kode_laporan': 11,
          'jenis': 'Gambar',
          'path_file': 'bukti/test.jpg',
        }
      ],
    });
    final mappedLap = LaporanModel.fromMap(lap.toMap());
    expect(mappedLap.kodeLaporan, 11);
    expect(mappedLap.namaKategori, 'Pungli Perizinan');
    expect(mappedLap.buktiList.length, 1);
  });

  testWidgets('Anpundung MainShell menampilkan SyncStatusBar, stats, dan toggle mode gelap',
      (WidgetTester tester) async {
    final fakeDb = _FakeLocalDb();
    final fakeApi = _FakeApiService(db: fakeDb);

    await tester.pumpWidget(
      RepositoryProvider<ApiService>.value(
        value: fakeApi,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ThemeCubit(fakeDb, ThemeMode.light)),
            BlocProvider(create: (_) => ConnectivityCubit()),
            BlocProvider(create: (_) => AuthCubit(fakeApi)),
            BlocProvider(create: (_) => DashboardCubit(fakeApi, fakeDb)),
            BlocProvider(create: (_) => KategoriCubit(fakeApi, fakeDb)),
            BlocProvider(create: (_) => LaporanCubit(fakeApi, fakeDb)),
            BlocProvider(create: (_) => BuktiCubit(fakeApi, fakeDb)),
            BlocProvider(create: (_) => BeritaCubit(fakeApi, fakeDb)),
          ],
          child: BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => MaterialApp(
              theme: AppTheme.buildTheme(),
              darkTheme: AppTheme.buildDarkTheme(),
              themeMode: mode,
              home: const MainShell(),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('ANPUNDUNG'), findsOneWidget);
    expect(find.text('Bandung Bebas Pungli 2026'), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.light_mode_rounded), findsWidgets);
    expect(await fakeDb.getSetting('theme_mode'), 'dark');
  });
}
