import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';

sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthGuest extends AuthState {
  const AuthGuest();
}

class AuthAuthenticated extends AuthState {
  final UserModel user;
  const AuthAuthenticated(this.user);
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

/// Mengelola sesi login berbasis token, registrasi, pembaruan profil, dan logout.
class AuthCubit extends Cubit<AuthState> {
  final ApiService _api;

  AuthCubit(this._api) : super(const AuthInitial());

  UserModel? get currentUser => switch (state) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  bool get isLoggedIn => currentUser != null;

  Future<void> checkSession() async {
    emit(const AuthLoading());
    final saved = await _api.getSavedUser();
    if (saved == null || saved.token.isEmpty) {
      emit(const AuthGuest());
      return;
    }

    try {
      final fresh = await _api.getProfile();
      emit(AuthAuthenticated(fresh));
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        emit(const AuthGuest());
      } else {
        // Server sementara offline: tetap pertahankan sesi lokal agar UX tidak putus.
        emit(AuthAuthenticated(saved));
      }
    }
  }

  Future<bool> login({required String email, required String password}) async {
    emit(const AuthLoading());
    try {
      final user = await _api.login(email: email, password: password);
      emit(AuthAuthenticated(user));
      return true;
    } on ApiException catch (e) {
      emit(AuthError(e.message));
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final user = await _api.register(
        name: name,
        email: email,
        password: password,
      );
      emit(AuthAuthenticated(user));
      return true;
    } on ApiException catch (e) {
      emit(AuthError(e.message));
      return false;
    }
  }

  Future<String?> updateProfile({
    required String name,
    String? password,
  }) async {
    try {
      final updated = await _api.updateProfile(name: name, password: password);
      emit(AuthAuthenticated(updated));
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {
      await _api.clearSession();
    }
    emit(const AuthGuest());
  }

  void enterGuestMode() {
    emit(const AuthGuest());
  }
}
