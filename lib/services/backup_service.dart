import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  /// List of all preference keys to backup
  static const List<String> _backupKeys = [
    // User credentials
    'username',
    'api_key',
    
    // Language and theme
    'language',
    'theme_mode',
    
    // Settings provider
    'host',
    'content_18_plus',
    'post_quality',
    'blacklist_enabled',
    
    // Privacy settings
    'privacy_hide_in_task_switcher',
    'privacy_disguise_app',
    'privacy_start_in_search',
    'privacy_pin_enabled',
    'privacy_pin_code',
    'privacy_biometrics_enabled',
    'privacy_auto_lock',
    'privacy_instant_lock',
    'privacy_pin_for_links',
    
    // Search and tags settings
    'search_safe_mode',
    'search_autocomplete',
    'search_search_history',
    'search_tag_suggestions',
    'search_recent_tags_count',
    'search_default_sort',
    'search_blur_explicit',
    'search_hide_ai',
    
    // Grid customization
    'grid_show_statistics',
    'grid_post_height',
    'grid_posts_per_row',
    'grid_posts_per_page',
    'grid_load_thumbnails',
    'grid_rounded_corners',
    'grid_corner_radius',
    'grid_spacing',
    'grid_show_video_icon',
    'grid_show_gif_icon',
    'grid_show_rating_badge',
    'grid_show_favorites_count',
    'grid_show_score',
    
    // Post view settings
    'post_always_expand_tags',
    'post_always_expand_description',
    'post_show_back_button',
    'post_load_high_res_images',
    'post_edge_navigation',
    'post_keep_screen_on',
    'post_hide_status_bar',
    'post_hide_navigation_bar',
    'post_default_video_quality',
    'post_default_video_format',
    'post_mute_videos',
    'post_landscape_fullscreen_videos',
    'post_fullscreen_videos',
    'post_vote_on_favorite',
    'post_vote_on_download',
    'post_favorite_on_download',
    'post_hold_to_unfavorite',
    'post_hide_post_score',
    'post_preview_on_swipe',
    'post_fullscreen_menu_button',
    'post_hide_comments_button',
    'post_pull_to_close',
    'post_data_saver_mode',
    'post_disable_share_options',
    
    // Storage settings
    'storage_use_custom_location',
    'storage_custom_download_path',
    'storage_overwrite_downloads',
    'storage_filename_template',
    'storage_hide_downloaded_posts',
    'storage_limit_cache_size',
    'storage_cache_size_mb',
    
    // Saved searches
    'saved_searches',
    
    // Followed tags
    'followed_tags',
    
    // Blacklist
    'blacklist_tags',
  ];

  /// Export all app settings to a JSON file
  Future<Map<String, dynamic>> exportSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> data = {
      'app_version': '1.0.0',
      'export_date': DateTime.now().toIso8601String(),
      'settings': {},
    };

    for (final key in _backupKeys) {
      final value = prefs.get(key);
      if (value != null) {
        data['settings'][key] = value;
      }
    }

    return data;
  }

  /// Export settings and let user choose where to save
  Future<bool> exportToFile(BuildContext context) async {
    try {
      final data = await exportSettings();
      final jsonString = const JsonEncoder.withIndent('  ').convert(data);
      
      // Create temporary file
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final tempFile = File('${tempDir.path}/app621_backup_$timestamp.json');
      await tempFile.writeAsString(jsonString);
      
      // Let user choose where to save
      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Save backup file',
        fileName: 'app621_backup_${DateTime.now().toString().split(' ')[0]}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(jsonString),
      );
      
      // Clean up temp file
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
      
      return result != null;
    } catch (e) {
      debugPrint('Error exporting settings: $e');
      return false;
    }
  }

  /// Import settings from a JSON file
  Future<bool> importFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        return false;
      }

      final file = result.files.first;
      String jsonString;
      
      if (file.bytes != null) {
        jsonString = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        final fileData = File(file.path!);
        jsonString = await fileData.readAsString();
      } else {
        return false;
      }

      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      
      // Validate backup file
      if (!data.containsKey('settings') || !data.containsKey('app_version')) {
        throw Exception('Invalid backup file format');
      }

      final settings = data['settings'] as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();

      // Import each setting
      for (final entry in settings.entries) {
        final key = entry.key;
        final value = entry.value;

        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is List) {
          await prefs.setStringList(key, value.cast<String>());
        }
      }

      return true;
    } catch (e) {
      debugPrint('Error importing settings: $e');
      return false;
    }
  }

  /// Get backup info from file without importing
  Future<Map<String, dynamic>?> getBackupInfo(String path) async {
    try {
      final file = File(path);
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      
      return {
        'app_version': data['app_version'],
        'export_date': data['export_date'],
        'settings_count': (data['settings'] as Map).length,
      };
    } catch (e) {
      return null;
    }
  }
}
