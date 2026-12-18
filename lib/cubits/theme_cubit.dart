import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

/// Mengelola tema Terang / Gelap Anpundung yang disimpan di tabel `settings` SQLite.
class ThemeCubit extends Cubit<ThemeMode> {
  final LocalDb db;

  ThemeCubit(this.db, ThemeMode initialMode) : super(initialMode);

  bool get isDark => state == ThemeMode.dark;

  static Future<ThemeMode> loadSavedTheme(LocalDb db) async {
    final value = await db.getSetting('theme_mode');
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggleTheme() async {
    final newMode = isDark ? ThemeMode.light : ThemeMode.dark;
    emit(newMode);
    await db.saveSetting('theme_mode', newMode.name);
  }
}
