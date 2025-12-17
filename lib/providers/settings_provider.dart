import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider with ChangeNotifier {
  String _postQuality = 'medium'; // low, medium, high
  String _thumbnailQuality = 'low'; // low, medium

  String get postQuality => _postQuality;
  String get thumbnailQuality => _thumbnailQuality;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _postQuality = prefs.getString('post_quality') ?? 'medium';
    _thumbnailQuality = prefs.getString('thumbnail_quality') ?? 'low';
    notifyListeners();
  }

  Future<void> setPostQuality(String quality) async {
    _postQuality = quality;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('post_quality', quality);
    notifyListeners();
  }

  Future<void> setThumbnailQuality(String quality) async {
    _thumbnailQuality = quality;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('thumbnail_quality', quality);
    notifyListeners();
  }
}
