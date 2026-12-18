import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/laporan_model.dart';
import '../models/upload_file_data.dart';
import '../services/api_service.dart';

sealed class LaporanState {
  const LaporanState();
}

class LaporanInitial extends LaporanState {
  const LaporanInitial();
}

class LaporanLoading extends LaporanState {
  const LaporanLoading();
}

class LaporanLoaded extends LaporanState {
  final List<LaporanModel> laporans;
  final int? selectedKategoriId;
  final String searchQuery;

  const LaporanLoaded({
    required this.laporans,
    this.selectedKategoriId,
    this.searchQuery = '',
  });
}

class LaporanError extends LaporanState {
  final String message;
  final bool requiresAuth;

  const LaporanError(this.message, {this.requiresAuth = false});
}

/// Mengelola state CRUD Laporan Pungli dan lampiran bukti terkait.
class LaporanCubit extends Cubit<LaporanState> {
  final ApiService _api;
  int? _activeKategoriId;
  String _activeQuery = '';

  LaporanCubit(this._api) : super(const LaporanInitial());

  int? get activeKategoriId => _activeKategoriId;
  String get activeQuery => _activeQuery;

  List<LaporanModel> get currentLaporans => switch (state) {
    LaporanLoaded(:final laporans) => laporans,
    _ => const [],
  };

  Future<void> loadLaporans({
    int? idKategori,
    String? query,
    bool clearKategori = false,
  }) async {
    if (clearKategori) {
      _activeKategoriId = null;
    } else if (idKategori != null) {
      _activeKategoriId = idKategori;
    }
    if (query != null) {
      _activeQuery = query;
    }

    emit(const LaporanLoading());
    try {
      final token = await _api.getToken();
      if (token == null || token.isEmpty) {
        emit(
          const LaporanError(
            'Silakan login untuk melihat dan mengelola riwayat laporan Anda.',
            requiresAuth: true,
          ),
        );
        return;
      }

      final list = await _api.getLaporans(
        idKategori: _activeKategoriId,
        query: _activeQuery,
      );
      emit(
        LaporanLoaded(
          laporans: list,
          selectedKategoriId: _activeKategoriId,
          searchQuery: _activeQuery,
        ),
      );
    } on ApiException catch (e) {
      emit(LaporanError(e.message, requiresAuth: e.isUnauthorized));
    }
  }

  /// Membuat laporan baru dan langsung mengunggah file bukti bila dipilih pengguna.
  Future<({LaporanModel? laporan, String? error})> createLaporan({
    required String judul,
    required String tanggal,
    required String alamat,
    required String deskripsi,
    required int idKategori,
    UploadFileData? buktiFile,
    String? buktiDeskripsi,
  }) async {
    try {
      var created = await _api.createLaporan(
        judul: judul,
        tanggal: tanggal,
        alamat: alamat,
        deskripsi: deskripsi,
        idKategori: idKategori,
      );

      if (buktiFile != null) {
        await _api.uploadBukti(
          kodeLaporan: created.kodeLaporan,
          file: buktiFile,
          deskripsi: buktiDeskripsi,
        );
        created = await _api.getLaporanDetail(created.kodeLaporan);
      }

      await loadLaporans();
      return (laporan: created, error: null);
    } on ApiException catch (e) {
      return (laporan: null, error: e.message);
    }
  }

  Future<({LaporanModel? laporan, String? error})> updateLaporan({
    required int kodeLaporan,
    required String judul,
    required String alamat,
    required String deskripsi,
    String? tanggal,
    int? idKategori,
    UploadFileData? buktiFile,
    String? buktiDeskripsi,
  }) async {
    try {
      var updated = await _api.updateLaporan(
        kodeLaporan: kodeLaporan,
        judul: judul,
        alamat: alamat,
        deskripsi: deskripsi,
        tanggal: tanggal,
        idKategori: idKategori,
      );

      if (buktiFile != null) {
        await _api.uploadBukti(
          kodeLaporan: kodeLaporan,
          file: buktiFile,
          deskripsi: buktiDeskripsi,
        );
        updated = await _api.getLaporanDetail(kodeLaporan);
      }

      await loadLaporans();
      return (laporan: updated, error: null);
    } on ApiException catch (e) {
      return (laporan: null, error: e.message);
    }
  }

  Future<String?> deleteLaporan(int kodeLaporan) async {
    try {
      await _api.deleteLaporan(kodeLaporan);
      await loadLaporans();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<({LaporanModel? laporan, String? error})> uploadBuktiToLaporan({
    required int kodeLaporan,
    required UploadFileData file,
    String? deskripsi,
  }) async {
    try {
      await _api.uploadBukti(
        kodeLaporan: kodeLaporan,
        file: file,
        deskripsi: deskripsi,
      );
      final detail = await _api.getLaporanDetail(kodeLaporan);
      await loadLaporans();
      return (laporan: detail, error: null);
    } on ApiException catch (e) {
      return (laporan: null, error: e.message);
    }
  }

  Future<({LaporanModel? laporan, String? error})> deleteBuktiFromLaporan({
    required int kodeLaporan,
    required int kodeBukti,
  }) async {
    try {
      await _api.deleteBukti(kodeBukti);
      final detail = await _api.getLaporanDetail(kodeLaporan);
      await loadLaporans();
      return (laporan: detail, error: null);
    } on ApiException catch (e) {
      return (laporan: null, error: e.message);
    }
  }

  void clear() {
    _activeKategoriId = null;
    _activeQuery = '';
    emit(
      const LaporanError(
        'Silakan login untuk melihat dan mengelola riwayat laporan Anda.',
        requiresAuth: true,
      ),
    );
  }
}
