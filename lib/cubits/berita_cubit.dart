import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/berita_model.dart';
import '../services/api_service.dart';

sealed class BeritaState {
  const BeritaState();
}

class BeritaInitial extends BeritaState {
  const BeritaInitial();
}

class BeritaLoading extends BeritaState {
  const BeritaLoading();
}

class BeritaLoaded extends BeritaState {
  final List<BeritaModel> beritaList;
  final List<BeritaModel> savedList;

  const BeritaLoaded({required this.beritaList, required this.savedList});

  bool isSaved(int id) => savedList.any((item) => item.id == id);
}

class BeritaError extends BeritaState {
  final String message;
  const BeritaError(this.message);
}

/// Mengelola daftar berita anti-pungli dari API serta daftar berita tersimpan lokal.
class BeritaCubit extends Cubit<BeritaState> {
  final ApiService _api;

  BeritaCubit(this._api) : super(const BeritaInitial());

  Future<void> loadBerita() async {
    emit(const BeritaLoading());
    try {
      final list = await _api.getBerita();
      final saved = await _api.getSavedBerita();
      emit(BeritaLoaded(beritaList: list, savedList: saved));
    } on ApiException catch (e) {
      emit(BeritaError(e.message));
    }
  }

  Future<bool> toggleSaved(BeritaModel item) async {
    final current = state;
    final currentSaved = current is BeritaLoaded
        ? List<BeritaModel>.from(current.savedList)
        : await _api.getSavedBerita();

    final exists = currentSaved.any((e) => e.id == item.id);
    if (exists) {
      currentSaved.removeWhere((e) => e.id == item.id);
    } else {
      currentSaved.insert(0, item);
    }
    await _api.saveSavedBerita(currentSaved);

    if (current is BeritaLoaded) {
      emit(
        BeritaLoaded(beritaList: current.beritaList, savedList: currentSaved),
      );
    }
    return !exists;
  }
}
