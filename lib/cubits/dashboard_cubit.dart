import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/dashboard_model.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

sealed class DashboardState {
  const DashboardState();
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardState {
  final DashboardStats stats;
  final bool isOffline;
  final bool isSyncing;
  final DateTime? lastSync;

  const DashboardLoaded(
    this.stats, {
    this.isOffline = false,
    this.isSyncing = false,
    this.lastSync,
  });
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);
}

/// Mengelola ringkasan statistik pelaporan pungli Kota Bandung dengan cache SQLite.
class DashboardCubit extends Cubit<DashboardState> {
  final ApiService _api;
  final LocalDb _db;

  DashboardCubit(this._api, this._db) : super(const DashboardInitial());

  Future<void> loadStats() async {
    final cached = await _db.getDashboardStats();
    final lastSync = await _db.getLastSync();
    if (cached != null) {
      emit(DashboardLoaded(cached, isSyncing: true, lastSync: lastSync));
    } else {
      emit(const DashboardLoading());
    }

    try {
      final stats = await _api.getDashboardStats();
      final now = DateTime.now();
      await _db.saveDashboardStats(stats);
      await _db.saveLastSync(now);
      emit(DashboardLoaded(stats, isOffline: false, lastSync: now));
    } on ApiException catch (e) {
      if (cached != null) {
        emit(
          DashboardLoaded(
            cached,
            isOffline: e.isNetworkError,
            lastSync: lastSync,
          ),
        );
      } else {
        emit(DashboardError(e.message));
      }
    }
  }
}
