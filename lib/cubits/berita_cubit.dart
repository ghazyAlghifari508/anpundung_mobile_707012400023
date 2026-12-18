import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/berita_model.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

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
  final bool isOffline;

  const BeritaLoaded({
    required this.beritaList,
    required this.savedList,
    this.isOffline = false,
  });

  bool isSaved(int id) => savedList.any((item) => item.id == id);
}

class BeritaError extends BeritaState {
  final String message;
  const BeritaError(this.message);
}

/// Mengelola daftar berita anti-pungli dari API serta cache SQLite.
class BeritaCubit extends Cubit<BeritaState> {
  final ApiService _api;
  final LocalDb _db;

  BeritaCubit(this._api, this._db) : super(const BeritaInitial());

  Future<void> loadBerita() async {
    final cached = await _db.getBerita();
    final saved = await _api.getSavedBerita();
    if (cached.isNotEmpty) {
      emit(BeritaLoaded(beritaList: cached, savedList: saved));
    } else if (state is BeritaInitial) {
      emit(const BeritaLoading());
    }

    try {
      final list = await _api.getBerita();
      await _db.replaceBerita(list);
      emit(BeritaLoaded(beritaList: list, savedList: saved, isOffline: false));
    } on ApiException catch (e) {
      if (cached.isNotEmpty) {
        emit(
          BeritaLoaded(
            beritaList: cached,
            savedList: saved,
            isOffline: e.isNetworkError,
          ),
        );
      } else {
        emit(BeritaError(e.message));
      }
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
        BeritaLoaded(
          beritaList: current.beritaList,
          savedList: currentSaved,
          isOffline: current.isOffline,
        ),
      );
    }
    return !exists;
  }
}
