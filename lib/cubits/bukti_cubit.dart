import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/bukti_model.dart';
import '../models/upload_file_data.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

sealed class BuktiState {
  const BuktiState();
}

class BuktiInitial extends BuktiState {
  const BuktiInitial();
}

class BuktiLoading extends BuktiState {
  const BuktiLoading();
}

class BuktiLoaded extends BuktiState {
  final List<BuktiModel> buktiList;
  final bool isOffline;
  const BuktiLoaded(this.buktiList, {this.isOffline = false});
}

class BuktiError extends BuktiState {
  final String message;
  final bool requiresAuth;

  const BuktiError(this.message, {this.requiresAuth = false});
}

/// Mengelola galeri bukti unggahan (offline-first SQLite) yang berelasi dengan laporan pengguna.
class BuktiCubit extends Cubit<BuktiState> {
  final ApiService _api;
  final LocalDb _db;

  BuktiCubit(this._api, this._db) : super(const BuktiInitial());

  Future<void> loadBukti({int? kodeLaporan}) async {
    final token = await _api.getToken();
    if (token == null || token.isEmpty) {
      emit(
        const BuktiError(
          'Silakan login untuk melihat bukti laporan yang telah diunggah.',
          requiresAuth: true,
        ),
      );
      return;
    }

    final cached = await _db.getBukti(kodeLaporan: kodeLaporan);
    if (cached.isNotEmpty) {
      emit(BuktiLoaded(cached));
    } else {
      emit(const BuktiLoading());
    }

    try {
      final items = await _api.getBukti(kodeLaporan: kodeLaporan);
      if (kodeLaporan == null) {
        await _db.replaceBukti(items);
      }
      emit(BuktiLoaded(items, isOffline: false));
    } on ApiException catch (e) {
      if (e.isNetworkError && cached.isNotEmpty) {
        emit(BuktiLoaded(cached, isOffline: true));
      } else {
        emit(BuktiError(e.message, requiresAuth: e.isUnauthorized));
      }
    }
  }

  Future<String?> uploadBukti({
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
      await loadBukti();
      return null;
    } on ApiException catch (e) {
      return e.isNetworkError
          ? 'Tidak ada koneksi. Upload bukti hanya bisa dilakukan saat online.'
          : e.message;
    }
  }

  Future<String?> deleteBukti(int kodeBukti) async {
    try {
      await _api.deleteBukti(kodeBukti);
      await loadBukti();
      return null;
    } on ApiException catch (e) {
      return e.isNetworkError
          ? 'Tidak ada koneksi. Penghapusan bukti hanya bisa dilakukan saat online.'
          : e.message;
    }
  }

  Future<void> clear() async {
    await _db.clearBukti();
    emit(const BuktiInitial());
  }
}
