import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GridCustomizationService extends ChangeNotifier {
  static final GridCustomizationService _instance = GridCustomizationService._internal();
  factory GridCustomizationService() => _instance;
  GridCustomizationService._internal();

  // Settings with defaults
  bool _showStatistics = true;
  bool _showInfoButton = true;
  bool _showNewPostIcon = true;
  bool _darkenViewedPosts = true;
  bool _hideViewedPosts = false;
  bool _showStatusColors = true;
  bool _enablePullToRefresh = false;
  int _postHeightPercent = 100; // 1-200
  int _postsPerRow = 3; // 1-9
  int _postsPerPage = 75; // 1-320
  bool _playGifs = false;
  bool _showNextPrevButtons = false;

  // Viewed posts tracking
  Set<int> _viewedPosts = {};

  // Getters
  bool get showStatistics => _showStatistics;
  bool get showInfoButton => _showInfoButton;
  bool get showNewPostIcon => _showNewPostIcon;
  bool get darkenViewedPosts => _darkenViewedPosts;
  bool get hideViewedPosts => _hideViewedPosts;
  bool get showStatusColors => _showStatusColors;
  bool get enablePullToRefresh => _enablePullToRefresh;
  int get postHeightPercent => _postHeightPercent;
  int get postsPerRow => _postsPerRow;
  int get postsPerPage => _postsPerPage;
  bool get playGifs => _playGifs;
  bool get showNextPrevButtons => _showNextPrevButtons;
  int get viewedPostsCount => _viewedPosts.length;
  Set<int> get viewedPosts => Set.unmodifiable(_viewedPosts);

  /// Initialize the service
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _showStatistics = prefs.getBool('grid_show_statistics') ?? true;
    _showInfoButton = prefs.getBool('grid_show_info_button') ?? true;
    _showNewPostIcon = prefs.getBool('grid_show_new_post_icon') ?? true;
    _darkenViewedPosts = prefs.getBool('grid_darken_viewed_posts') ?? true;
    _hideViewedPosts = prefs.getBool('grid_hide_viewed_posts') ?? false;
    _showStatusColors = prefs.getBool('grid_show_status_colors') ?? true;
    _enablePullToRefresh = prefs.getBool('grid_enable_pull_to_refresh') ?? false;
    _postHeightPercent = prefs.getInt('grid_post_height_percent') ?? 100;
    _postsPerRow = prefs.getInt('grid_posts_per_row') ?? 3;
    _postsPerPage = prefs.getInt('grid_posts_per_page') ?? 75;
    _playGifs = prefs.getBool('grid_play_gifs') ?? false;
    _showNextPrevButtons = prefs.getBool('grid_show_next_prev_buttons') ?? false;

    // Load viewed posts
    final viewedList = prefs.getStringList('viewed_posts') ?? [];
    _viewedPosts = viewedList.map((s) => int.tryParse(s) ?? 0).where((id) => id > 0).toSet();

    notifyListeners();
  }

  // Setters
  Future<void> setShowStatistics(bool value) async {
    _showStatistics = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_show_statistics', value);
    notifyListeners();
  }

  Future<void> setShowInfoButton(bool value) async {
    _showInfoButton = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_show_info_button', value);
    notifyListeners();
  }

  Future<void> setShowNewPostIcon(bool value) async {
    _showNewPostIcon = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_show_new_post_icon', value);
    notifyListeners();
  }

  Future<void> setDarkenViewedPosts(bool value) async {
    _darkenViewedPosts = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_darken_viewed_posts', value);
    notifyListeners();
  }

  Future<void> setHideViewedPosts(bool value) async {
    _hideViewedPosts = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_hide_viewed_posts', value);
    notifyListeners();
  }

  Future<void> setShowStatusColors(bool value) async {
    _showStatusColors = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_show_status_colors', value);
    notifyListeners();
  }

  Future<void> setEnablePullToRefresh(bool value) async {
    _enablePullToRefresh = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_enable_pull_to_refresh', value);
    notifyListeners();
  }

  Future<void> setPostHeightPercent(int value) async {
    _postHeightPercent = value.clamp(1, 200);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('grid_post_height_percent', _postHeightPercent);
    notifyListeners();
  }

  Future<void> setPostsPerRow(int value) async {
    _postsPerRow = value.clamp(1, 9);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('grid_posts_per_row', _postsPerRow);
    notifyListeners();
  }

  Future<void> setPostsPerPage(int value) async {
    _postsPerPage = value.clamp(1, 320);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('grid_posts_per_page', _postsPerPage);
    notifyListeners();
  }

  Future<void> setPlayGifs(bool value) async {
    _playGifs = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_play_gifs', value);
    notifyListeners();
  }

  Future<void> setShowNextPrevButtons(bool value) async {
    _showNextPrevButtons = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('grid_show_next_prev_buttons', value);
    notifyListeners();
  }

  /// Mark a post as viewed
  Future<void> markPostAsViewed(int postId) async {
    if (_viewedPosts.contains(postId)) return;
    
    _viewedPosts.add(postId);
    await _saveViewedPosts();
    notifyListeners();
  }

  /// Check if a post has been viewed
  bool isPostViewed(int postId) {
    return _viewedPosts.contains(postId);
  }

  /// Clear all viewed posts
  Future<void> clearViewedPosts() async {
    _viewedPosts.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('viewed_posts', []);
    notifyListeners();
  }

  /// Save viewed posts to SharedPreferences
  Future<void> _saveViewedPosts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('viewed_posts', _viewedPosts.map((id) => id.toString()).toList());
  }

  /// Get aspect ratio for grid items based on height percent
  double getAspectRatio() {
    // 100% = 1:1 aspect ratio
    // Higher percent = taller images (smaller aspect ratio)
    // Lower percent = shorter images (larger aspect ratio)
    return 100 / _postHeightPercent;
  }
}
