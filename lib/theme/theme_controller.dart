import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the active [ThemeMode] and persists changes across app restarts
class ThemeController extends ChangeNotifier {
  static const _key = 'themeMode';

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  /// Loads the saved theme from storage before the UI renders
  Future<void> load() async {
    final saved = await _prefs.getString(_key);
    _mode = ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.system,
    );
    notifyListeners();
  }

  /// Applies [mode] immediately for responsive UI, then persists it
  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    await _prefs.setString(_key, mode.name);
  }
}

final themeController = ThemeController();
