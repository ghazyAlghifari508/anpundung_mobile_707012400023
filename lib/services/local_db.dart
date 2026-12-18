import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/berita_model.dart';
import '../models/bukti_model.dart';
import '../models/dashboard_model.dart';
import '../models/kategori_model.dart';
import '../models/laporan_model.dart';
import '../models/user_model.dart';

/// Database lokal SQLite (`anpundung.db`) untuk sesi login, pengaturan tema/sync,
/// dan cache data offline (kategori, laporan, bukti, berita, statistik dashboard).
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'anpundung.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE session (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            role TEXT NOT NULL,
            login_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE kategoris (
            id INTEGER PRIMARY KEY,
            nama_kategori TEXT NOT NULL,
            deskripsi TEXT,
            laporan_count INTEGER NOT NULL DEFAULT 0,
            synced_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE laporans (
            kode_laporan INTEGER PRIMARY KEY,
            judul TEXT NOT NULL,
            tanggal TEXT NOT NULL,
            alamat TEXT NOT NULL,
            deskripsi TEXT NOT NULL,
            id_kategori INTEGER NOT NULL,
            user_id INTEGER NOT NULL,
            status_tindakan TEXT NOT NULL,
            nama_kategori TEXT,
            bukti_json TEXT,
            created_at TEXT,
            updated_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE bukti (
            kode_bukti INTEGER PRIMARY KEY,
            kode_laporan INTEGER NOT NULL,
            jenis TEXT NOT NULL,
            path_file TEXT NOT NULL,
            file_url TEXT,
            deskripsi TEXT,
            laporan_judul TEXT,
            created_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE berita (
            id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            slug TEXT NOT NULL,
            excerpt TEXT NOT NULL,
            content TEXT NOT NULL,
            image_url TEXT,
            published_at TEXT,
            created_at TEXT,
            synced_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE dashboard_cache (
            id INTEGER PRIMARY KEY,
            total_laporan INTEGER NOT NULL DEFAULT 0,
            status_pending INTEGER NOT NULL DEFAULT 0,
            status_proses INTEGER NOT NULL DEFAULT 0,
            status_selesai INTEGER NOT NULL DEFAULT 0,
            synced_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ==================== SESSION ====================

  Future<void> saveSession(UserModel user) async {
    final db = await database;
    final currentToken = user.token.isNotEmpty
        ? user.token
        : (await getToken() ?? '');
    await db.insert(
      'session',
      {
        'id': 1,
        'token': currentToken,
        ...user.toMap(),
        'login_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getToken() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    if (rows.isEmpty) return null;
    final token = rows.first['token'] as String?;
    return (token == null || token.isEmpty) ? null : token;
  }

  Future<UserModel?> getSessionUser() async {
    final db = await database;
    final rows = await db.query('session', where: 'id = 1');
    if (rows.isEmpty) return null;
    final user = UserModel.fromMap(rows.first);
    return user.token.isEmpty ? null : user;
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('session');
  }

  // ==================== SETTINGS ====================

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastSync() async {
    final value = await getSetting('last_sync');
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> saveLastSync(DateTime time) =>
      saveSetting('last_sync', time.toIso8601String());

  // ==================== DASHBOARD CACHE ====================

  Future<void> saveDashboardStats(DashboardStats stats) async {
    final db = await database;
    await db.insert(
      'dashboard_cache',
      stats.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DashboardStats?> getDashboardStats() async {
    final db = await database;
    final rows = await db.query('dashboard_cache', where: 'id = 1');
    return rows.isEmpty ? null : DashboardStats.fromMap(rows.first);
  }

  // ==================== KATEGORI CACHE ====================

  Future<void> replaceKategoris(List<KategoriModel> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('kategoris');
      final batch = txn.batch();
      for (final item in items) {
        batch.insert('kategoris', item.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<KategoriModel>> getKategoris() async {
    final db = await database;
    final rows = await db.query('kategoris', orderBy: 'id ASC');
    return rows.map(KategoriModel.fromMap).toList();
  }

  // ==================== LAPORAN CACHE ====================

  Future<void> replaceLaporans(List<LaporanModel> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('laporans');
      final batch = txn.batch();
      for (final item in items) {
        batch.insert('laporans', item.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> saveLaporan(LaporanModel item) async {
    final db = await database;
    await db.insert(
      'laporans',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<LaporanModel>> getLaporans({
    int? idKategori,
    String? query,
  }) async {
    final db = await database;
    final rows = await db.query('laporans', orderBy: 'kode_laporan DESC');
    var list = rows.map(LaporanModel.fromMap).toList();
    if (idKategori != null) {
      list = list.where((l) => l.idKategori == idKategori).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list
          .where(
            (l) =>
                l.judul.toLowerCase().contains(q) ||
                l.alamat.toLowerCase().contains(q) ||
                l.deskripsi.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  Future<LaporanModel?> getLaporan(int kodeLaporan) async {
    final db = await database;
    final rows = await db.query(
      'laporans',
      where: 'kode_laporan = ?',
      whereArgs: [kodeLaporan],
    );
    return rows.isEmpty ? null : LaporanModel.fromMap(rows.first);
  }

  Future<void> deleteLaporan(int kodeLaporan) async {
    final db = await database;
    await db.delete(
      'laporans',
      where: 'kode_laporan = ?',
      whereArgs: [kodeLaporan],
    );
  }

  Future<void> clearLaporans() async {
    final db = await database;
    await db.delete('laporans');
  }

  // ==================== BUKTI CACHE ====================

  Future<void> replaceBukti(List<BuktiModel> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('bukti');
      final batch = txn.batch();
      for (final item in items) {
        batch.insert('bukti', item.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<BuktiModel>> getBukti({int? kodeLaporan}) async {
    final db = await database;
    final rows = kodeLaporan == null
        ? await db.query('bukti', orderBy: 'kode_bukti DESC')
        : await db.query(
            'bukti',
            where: 'kode_laporan = ?',
            whereArgs: [kodeLaporan],
            orderBy: 'kode_bukti DESC',
          );
    return rows.map(BuktiModel.fromMap).toList();
  }

  Future<void> clearBukti() async {
    final db = await database;
    await db.delete('bukti');
  }

  // ==================== BERITA & BOOKMARK CACHE ====================

  Future<void> replaceBerita(List<BeritaModel> items) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete('berita');
      final batch = txn.batch();
      for (final item in items) {
        batch.insert('berita', {...item.toMap(), 'synced_at': now});
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<BeritaModel>> getBerita() async {
    final db = await database;
    final rows = await db.query('berita', orderBy: 'id DESC');
    return rows.map(BeritaModel.fromJson).toList();
  }

  Future<List<BeritaModel>> getSavedBerita() async {
    final raw = await getSetting('saved_berita_list');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(BeritaModel.fromJson)
        .toList();
  }

  Future<void> saveSavedBerita(List<BeritaModel> list) async {
    await saveSetting(
      'saved_berita_list',
      jsonEncode(list.map((e) => e.toMap()).toList()),
    );
  }
}
