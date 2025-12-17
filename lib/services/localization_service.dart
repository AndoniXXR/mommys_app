import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalizationService {
  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal();

  Map<String, dynamic> _localizedStrings = {};
  String _currentLanguageCode = 'en';

  String get currentLanguageCode => _currentLanguageCode;

  final List<Map<String, String>> supportedLanguages = [
    {'code': 'en', 'name': 'English', 'nativeName': 'English'},
    {'code': 'de', 'name': 'German', 'nativeName': 'Deutsch'},
    {'code': 'ru', 'name': 'Russian', 'nativeName': 'Русский'},
    {'code': 'es', 'name': 'Spanish', 'nativeName': 'Español'},
    {'code': 'es_419', 'name': 'Latin American Spanish', 'nativeName': 'Español Latinoamericano'},
    {'code': 'sv', 'name': 'Swedish', 'nativeName': 'Svenska'},
    {'code': 'cs', 'name': 'Czech', 'nativeName': 'Čeština'},
    {'code': 'ko', 'name': 'Korean', 'nativeName': '한국어'},
    {'code': 'it', 'name': 'Italian', 'nativeName': 'Italiano'},
    {'code': 'zh_CN', 'name': 'Simplified Chinese', 'nativeName': '简体中文'},
    {'code': 'pt_BR', 'name': 'Portuguese, Brazil', 'nativeName': 'Português Brasileiro'},
    {'code': 'pl', 'name': 'Polish', 'nativeName': 'Polski'},
    {'code': 'fr', 'name': 'French', 'nativeName': 'Français'},
  ];

  Future<void> load(String languageCode) async {
    try {
      String jsonString = await rootBundle.loadString('assets/i18n/$languageCode.json');
      Map<String, dynamic> jsonMap = json.decode(jsonString);
      _localizedStrings = jsonMap;
      _currentLanguageCode = languageCode;
    } catch (e) {
      print("Error loading language file for $languageCode: $e");
      // Fallback to English if file not found or error
      if (languageCode != 'en') {
        await load('en');
      }
    }
  }

  String translate(String key) {
    return _localizedStrings[key] ?? key;
  }
}
