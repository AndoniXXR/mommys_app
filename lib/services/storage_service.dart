import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService extends ChangeNotifier {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  // Settings with defaults
  bool _useCustomLocation = false;
  String _customDownloadPath = '';
  bool _overwriteDownloads = true;
  String _filenameTemplate = '%id%';
  bool _hideDownloadedPosts = false;
  bool _limitCacheSize = true;
  int _cacheSizeMb = 500;

  // Getters
  bool get useCustomLocation => _useCustomLocation;
  String get customDownloadPath => _customDownloadPath;
  bool get overwriteDownloads => _overwriteDownloads;
  String get filenameTemplate => _filenameTemplate;
  bool get hideDownloadedPosts => _hideDownloadedPosts;
  bool get limitCacheSize => _limitCacheSize;
  int get cacheSizeMb => _cacheSizeMb;

  /// Initialize the service
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _useCustomLocation = prefs.getBool('storage_use_custom_location') ?? false;
    _customDownloadPath = prefs.getString('storage_custom_download_path') ?? '';
    _overwriteDownloads = prefs.getBool('storage_overwrite_downloads') ?? true;
    _filenameTemplate = prefs.getString('storage_filename_template') ?? '%id%';
    _hideDownloadedPosts = prefs.getBool('storage_hide_downloaded_posts') ?? false;
    _limitCacheSize = prefs.getBool('storage_limit_cache_size') ?? true;
    _cacheSizeMb = prefs.getInt('storage_cache_size_mb') ?? 500;
    notifyListeners();
  }

  // Setters
  Future<void> setUseCustomLocation(bool value) async {
    _useCustomLocation = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('storage_use_custom_location', value);
    notifyListeners();
  }

  Future<void> setCustomDownloadPath(String value) async {
    _customDownloadPath = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('storage_custom_download_path', value);
    notifyListeners();
  }

  Future<void> setOverwriteDownloads(bool value) async {
    _overwriteDownloads = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('storage_overwrite_downloads', value);
    notifyListeners();
  }

  Future<void> setFilenameTemplate(String value) async {
    _filenameTemplate = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('storage_filename_template', value);
    notifyListeners();
  }

  Future<void> setHideDownloadedPosts(bool value) async {
    _hideDownloadedPosts = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('storage_hide_downloaded_posts', value);
    notifyListeners();
  }

  Future<void> setLimitCacheSize(bool value) async {
    _limitCacheSize = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('storage_limit_cache_size', value);
    notifyListeners();
  }

  Future<void> setCacheSizeMb(int value) async {
    _cacheSizeMb = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('storage_cache_size_mb', value);
    notifyListeners();
  }

  /// Generate filename from template and post data
  String generateFilename(Map<String, dynamic> postData) {
    String filename = _filenameTemplate;
    
    // Replace placeholders with actual values
    filename = filename.replaceAll('%id%', postData['id']?.toString() ?? 'unknown');
    filename = filename.replaceAll('%md5%', postData['file']?['md5'] ?? 'unknown');
    
    // Artist tags
    final artists = (postData['tags']?['artist'] as List<dynamic>?)?.join('_') ?? 'unknown_artist';
    filename = filename.replaceAll('%artist%', artists);
    
    // Character tags
    final characters = (postData['tags']?['character'] as List<dynamic>?)?.join('_') ?? 'unknown_character';
    filename = filename.replaceAll('%characters%', characters);
    
    // Copyright tags
    final copyrights = (postData['tags']?['copyright'] as List<dynamic>?)?.join('_') ?? 'unknown_copyright';
    filename = filename.replaceAll('%copyright%', copyrights);
    
    // Species tags
    final species = (postData['tags']?['species'] as List<dynamic>?)?.join('_') ?? 'unknown_species';
    filename = filename.replaceAll('%species%', species);
    
    // Rating
    filename = filename.replaceAll('%rating%', postData['rating'] ?? 'unknown');
    
    // Score
    filename = filename.replaceAll('%score%', postData['score']?['total']?.toString() ?? '0');
    
    // Date (created_at)
    final createdAt = postData['created_at']?.toString().split('T').first ?? 'unknown_date';
    filename = filename.replaceAll('%date%', createdAt);
    
    // Extension
    final ext = postData['file']?['ext'] ?? 'unknown';
    filename = filename.replaceAll('%ext%', ext);
    
    // Clean filename - remove invalid characters
    filename = filename.replaceAll(RegExp(r'[<>:"|?*]'), '_');
    
    // Handle subfolders (don't clean slashes)
    // Limit each path segment length
    final segments = filename.split('/');
    for (int i = 0; i < segments.length; i++) {
      if (segments[i].length > 200) {
        segments[i] = segments[i].substring(0, 200);
      }
    }
    filename = segments.join('/');
    
    return filename;
  }

  /// Get the prefix for hidden files
  String getFilenamePrefix() {
    return _hideDownloadedPosts ? '.' : '';
  }
}
