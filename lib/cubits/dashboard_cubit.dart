import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/dashboard_model.dart';
import '../services/api_service.dart';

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
  const DashboardLoaded(this.stats);
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);
}

/// Mengelola ringkasan statistik pelaporan pungli Kota Bandung.
class DashboardCubit extends Cubit<DashboardState> {
  final ApiService _api;

  DashboardCubit(this._api) : super(const DashboardInitial());

  Future<void> loadStats() async {
    emit(const DashboardLoading());
    try {
      final stats = await _api.getDashboardStats();
      emit(DashboardLoaded(stats));
    } on ApiException catch (e) {
      emit(DashboardError(e.message));
    }
  }
}
