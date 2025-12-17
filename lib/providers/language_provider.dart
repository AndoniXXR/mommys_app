/// ===========================================================================
/// LANGUAGE PROVIDER - Multi-Language Support
/// ===========================================================================
/// 
/// This provider manages the application's localization system.
/// Supports multiple languages loaded from JSON files in assets/i18n/:
/// 
/// - en.json (English)
/// - es.json (Spanish/Español)
/// - de.json (German/Deutsch)
/// - fr.json (French/Français)
/// 
/// Uses ChangeNotifier for reactive UI updates when language changes.
/// ===========================================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/localization_service.dart';

/// Provider for managing app language and translations
class LanguageProvider extends ChangeNotifier {
  /// Service that handles loading and parsing translation files
  final LocalizationService _localizationService = LocalizationService();

  /// Get the current language code (e.g., 'en', 'es', 'de', 'fr')
  String get currentLanguage => _localizationService.currentLanguageCode;

  /// Initialize the provider by loading saved language preference
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLanguage = prefs.getString('language_code') ?? 'en';
    await _localizationService.load(savedLanguage);
    notifyListeners();
  }

  /// Change the app language and save preference
  /// [languageCode] - Two-letter language code (en, es, de, fr)
  Future<void> changeLanguage(String languageCode) async {
    await _localizationService.load(languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', languageCode);
    notifyListeners();
  }

  /// Get translated string for a key
  /// [key] - The translation key from the JSON file
  /// Returns the translated string or the key itself if not found
  String translate(String key) {
    return _localizationService.translate(key);
  }
}
