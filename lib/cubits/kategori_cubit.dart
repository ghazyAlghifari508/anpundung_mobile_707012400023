import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/kategori_model.dart';
import '../services/api_service.dart';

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
  const KategoriLoaded(this.kategoris);
}

class KategoriError extends KategoriState {
  final String message;
  const KategoriError(this.message);
}

/// Mengelola data Kategori Pungli dan relasi jumlah laporan per kategori.
class KategoriCubit extends Cubit<KategoriState> {
  final ApiService _api;

  KategoriCubit(this._api) : super(const KategoriInitial());

  List<KategoriModel> get currentKategoris => switch (state) {
    KategoriLoaded(:final kategoris) => kategoris,
    _ => const [],
  };

  Future<void> loadKategoris() async {
    emit(const KategoriLoading());
    try {
      final list = await _api.getKategoris();
      emit(KategoriLoaded(list));
    } on ApiException catch (e) {
      emit(KategoriError(e.message));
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
      return e.message;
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
      return e.message;
    }
  }

  Future<String?> deleteKategori(int id) async {
    try {
      await _api.deleteKategori(id);
      await loadKategoris();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
