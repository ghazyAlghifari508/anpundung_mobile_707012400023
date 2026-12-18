import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/kategori_model.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

sealed class KategoriState {
  const KategoriState();
}

class KategoriInitial extends KategoriState {
  const KategoriInitial();
}

class KategoriLoading extends KategoriState {
  const KategoriLoading();
}

class KategoriLoaded extends KategoriState {
  final List<KategoriModel> kategoris;
  final bool isOffline;
  final DateTime? lastSync;

  const KategoriLoaded(
    this.kategoris, {
    this.isOffline = false,
    this.lastSync,
  });
}

class KategoriError extends KategoriState {
  final String message;
  const KategoriError(this.message);
}

/// Mengelola data Kategori Pungli (offline-first SQLite) dan relasi ke Laporan.
class KategoriCubit extends Cubit<KategoriState> {
  final ApiService _api;
  final LocalDb _db;

  KategoriCubit(this._api, this._db) : super(const KategoriInitial());

  List<KategoriModel> get currentKategoris => switch (state) {
    KategoriLoaded(:final kategoris) => kategoris,
    _ => const [],
  };

  Future<void> loadKategoris() async {
    final cached = await _db.getKategoris();
    final lastSync = await _db.getLastSync();
    if (cached.isNotEmpty) {
      emit(KategoriLoaded(cached, lastSync: lastSync));
    } else if (state is KategoriInitial) {
      emit(const KategoriLoading());
    }

    try {
      final list = await _api.getKategoris();
      final now = DateTime.now();
      await _db.replaceKategoris(list);
      await _db.saveLastSync(now);
      emit(KategoriLoaded(list, isOffline: false, lastSync: now));
    } on ApiException catch (e) {
      if (cached.isNotEmpty) {
        emit(
          KategoriLoaded(
            cached,
            isOffline: e.isNetworkError,
            lastSync: lastSync,
          ),
        );
      } else {
        emit(KategoriError(e.message));
      }
    }
  }

  Future<String?> createKategori({
    required String namaKategori,
    String? deskripsi,
  }) async {
    try {
      await _api.createKategori(
        namaKategori: namaKategori,
        deskripsi: deskripsi,
      );
      await loadKategoris();
      return null;
    } on ApiException catch (e) {
      return e.isNetworkError
          ? 'Tidak ada koneksi. Penambahan kategori hanya bisa dilakukan saat online.'
          : e.message;
    }
  }

  Future<String?> updateKategori({
    required int id,
    required String namaKategori,
    String? deskripsi,
  }) async {
    try {
      await _api.updateKategori(
        id: id,
        namaKategori: namaKategori,
        deskripsi: deskripsi,
      );
      await loadKategoris();
      return null;
    } on ApiException catch (e) {
      return e.isNetworkError
          ? 'Tidak ada koneksi. Perubahan kategori hanya bisa dilakukan saat online.'
          : e.message;
    }
  }

  Future<String?> deleteKategori(int id) async {
    try {
      await _api.deleteKategori(id);
      await loadKategoris();
      return null;
    } on ApiException catch (e) {
      return e.isNetworkError
          ? 'Tidak ada koneksi. Penghapusan kategori hanya bisa dilakukan saat online.'
          : e.message;
    }
  }
}
