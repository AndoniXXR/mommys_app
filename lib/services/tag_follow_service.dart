import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FollowedTag {
  final String tag;
  final DateTime addedAt;
  int lastPostId;

  FollowedTag({
    required this.tag,
    required this.addedAt,
    this.lastPostId = 0,
  });

  Map<String, dynamic> toJson() => {
    'tag': tag,
    'addedAt': addedAt.toIso8601String(),
    'lastPostId': lastPostId,
  };

  factory FollowedTag.fromJson(Map<String, dynamic> json) => FollowedTag(
    tag: json['tag'],
    addedAt: DateTime.parse(json['addedAt']),
    lastPostId: json['lastPostId'] ?? 0,
  );
}

class TagFollowService extends ChangeNotifier {
  static final TagFollowService _instance = TagFollowService._internal();
  factory TagFollowService() => _instance;
  TagFollowService._internal();

  // Settings
  bool _tagFollowingEnabled = true;
  bool _unmeteredNetworkOnly = false;
  int _checkIntervalMinutes = 60; // Default 1 hour
  bool _showTagsInNotification = true;
  bool _indicateInSavedSearches = true;
  
  // Followed tags
  List<FollowedTag> _followedTags = [];

  // Getters
  bool get tagFollowingEnabled => _tagFollowingEnabled;
  bool get unmeteredNetworkOnly => _unmeteredNetworkOnly;
  int get checkIntervalMinutes => _checkIntervalMinutes;
  bool get showTagsInNotification => _showTagsInNotification;
  bool get indicateInSavedSearches => _indicateInSavedSearches;
  List<FollowedTag> get followedTags => List.unmodifiable(_followedTags);

  /// Initialize the service
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _tagFollowingEnabled = prefs.getBool('tag_following_enabled') ?? true;
    _unmeteredNetworkOnly = prefs.getBool('unmetered_network_only') ?? false;
    _checkIntervalMinutes = prefs.getInt('check_interval_minutes') ?? 60;
    _showTagsInNotification = prefs.getBool('show_tags_in_notification') ?? true;
    _indicateInSavedSearches = prefs.getBool('indicate_in_saved_searches') ?? true;
    
    // Load followed tags
    final tagsJson = prefs.getString('followed_tags');
    if (tagsJson != null) {
      final List<dynamic> tagsList = json.decode(tagsJson);
      _followedTags = tagsList.map((t) => FollowedTag.fromJson(t)).toList();
    }
    
    notifyListeners();
  }

  /// Save followed tags to SharedPreferences
  Future<void> _saveFollowedTags() async {
    final prefs = await SharedPreferences.getInstance();
    final tagsJson = json.encode(_followedTags.map((t) => t.toJson()).toList());
    await prefs.setString('followed_tags', tagsJson);
  }

  // Setters
  Future<void> setTagFollowingEnabled(bool value) async {
    _tagFollowingEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tag_following_enabled', value);
    notifyListeners();
  }

  Future<void> setUnmeteredNetworkOnly(bool value) async {
    _unmeteredNetworkOnly = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('unmetered_network_only', value);
    notifyListeners();
  }

  Future<void> setCheckIntervalMinutes(int minutes) async {
    _checkIntervalMinutes = minutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('check_interval_minutes', minutes);
    notifyListeners();
  }

  Future<void> setShowTagsInNotification(bool value) async {
    _showTagsInNotification = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_tags_in_notification', value);
    notifyListeners();
  }

  Future<void> setIndicateInSavedSearches(bool value) async {
    _indicateInSavedSearches = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('indicate_in_saved_searches', value);
    notifyListeners();
  }

  /// Add a tag to follow
  Future<void> addFollowedTag(String tag) async {
    final normalizedTag = tag.trim().toLowerCase();
    if (normalizedTag.isEmpty) return;
    
    // Check if already following
    if (_followedTags.any((t) => t.tag == normalizedTag)) return;
    
    _followedTags.add(FollowedTag(
      tag: normalizedTag,
      addedAt: DateTime.now(),
    ));
    
    await _saveFollowedTags();
    notifyListeners();
  }

  /// Remove a followed tag
  Future<void> removeFollowedTag(String tag) async {
    _followedTags.removeWhere((t) => t.tag == tag);
    await _saveFollowedTags();
    notifyListeners();
  }

  /// Update the last seen post ID for a tag
  Future<void> updateLastPostId(String tag, int postId) async {
    final index = _followedTags.indexWhere((t) => t.tag == tag);
    if (index != -1) {
      _followedTags[index].lastPostId = postId;
      await _saveFollowedTags();
    }
  }

  /// Get interval as display string
  String getIntervalDisplayString() {
    if (_checkIntervalMinutes < 60) {
      return '$_checkIntervalMinutes minutos';
    } else {
      final hours = _checkIntervalMinutes ~/ 60;
      return hours == 1 ? '1 hora' : '$hours horas';
    }
  }
}
