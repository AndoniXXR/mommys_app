import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/localization_service.dart';

class LanguageProvider extends ChangeNotifier {
  final LocalizationService _localizationService = LocalizationService();

  String get currentLanguage => _localizationService.currentLanguageCode;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLanguage = prefs.getString('language_code') ?? 'en';
    await _localizationService.load(savedLanguage);
    notifyListeners();
  }

  Future<void> changeLanguage(String languageCode) async {
    await _localizationService.load(languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', languageCode);
    notifyListeners();
  }

  String translate(String key) {
    return _localizationService.translate(key);
  }
}
