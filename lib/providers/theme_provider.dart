/// ===========================================================================
/// THEME PROVIDER - Dark/Light Theme Management
/// ===========================================================================
/// 
/// This provider manages the application's visual theme.
/// Supports three theme modes:
/// 
/// - Dark: Dark background with light text (default)
/// - Light: Light background with dark text
/// - System: Follow device system theme setting
/// 
/// Uses Material 3 design with blue as the seed color.
/// ===========================================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for managing app theme (dark/light/system)
class ThemeProvider extends ChangeNotifier {
  /// Current theme mode - defaults to dark
  ThemeMode _themeMode = ThemeMode.dark;

  /// Get the current theme mode
  ThemeMode get themeMode => _themeMode;

  /// Initialize the provider by loading saved theme preference
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('theme_mode');
    if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    } else if (savedTheme == 'system') {
      _themeMode = ThemeMode.system;
    } else {
      _themeMode = ThemeMode.dark;
    }
    notifyListeners();
  }

  /// Change the theme mode and save preference
  /// [mode] - ThemeMode.dark, ThemeMode.light, or ThemeMode.system
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    String modeStr = 'dark';
    if (mode == ThemeMode.light) modeStr = 'light';
    if (mode == ThemeMode.system) modeStr = 'system';
    
    await prefs.setString('theme_mode', modeStr);
    notifyListeners();
  }
}
