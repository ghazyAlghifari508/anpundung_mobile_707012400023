import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/bukti_model.dart';
import '../models/upload_file_data.dart';
import '../services/api_service.dart';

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
  const BuktiLoaded(this.buktiList);
}

class BuktiError extends BuktiState {
  final String message;
  final bool requiresAuth;

  const BuktiError(this.message, {this.requiresAuth = false});
}

/// Mengelola galeri bukti unggahan yang berelasi dengan laporan pengguna.
class BuktiCubit extends Cubit<BuktiState> {
  final ApiService _api;

  BuktiCubit(this._api) : super(const BuktiInitial());

  Future<void> loadBukti({int? kodeLaporan}) async {
    emit(const BuktiLoading());
    try {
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

      final items = await _api.getBukti(kodeLaporan: kodeLaporan);
      emit(BuktiLoaded(items));
    } on ApiException catch (e) {
      emit(BuktiError(e.message, requiresAuth: e.isUnauthorized));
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
      return e.message;
    }
  }

  Future<String?> deleteBukti(int kodeBukti) async {
    try {
      await _api.deleteBukti(kodeBukti);
      await loadBukti();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
