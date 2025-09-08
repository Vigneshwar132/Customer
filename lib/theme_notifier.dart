import 'package:flutter/material.dart';

class ThemeNotifier extends ChangeNotifier {
  // Private field to hold current theme mode, initially light
  ThemeMode _themeMode = ThemeMode.light;

  // Getter to access current theme mode
  ThemeMode get themeMode => _themeMode;

  // Method to update the theme mode and notify listeners
  void toggleTheme(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  // Optional: Method to explicitly set a theme mode
  void setTheme(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }
}
