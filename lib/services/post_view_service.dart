import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PostViewService extends ChangeNotifier {
  static final PostViewService _instance = PostViewService._internal();
  factory PostViewService() => _instance;
  PostViewService._internal();

  // Settings with defaults
  bool _alwaysExpandTags = true;
  bool _alwaysExpandDescription = true;
  bool _showBackButton = true;
  bool _loadHighResImages = true;
  bool _edgeNavigation = true;
  bool _keepScreenOn = false;
  bool _hideStatusBar = false;
  bool _hideNavigationBar = false;
  String _defaultVideoQuality = '720p'; // original, 720p, 480p
  String _defaultVideoFormat = 'mp4'; // webm, mp4
  bool _muteVideos = false;
  bool _landscapeFullscreenVideos = false;
  bool _fullscreenVideos = true;
  bool _voteOnFavorite = false;
  bool _voteOnDownload = false;
  bool _favoriteOnDownload = false;
  bool _holdToUnfavorite = false;
  bool _hidePostScore = false;
  bool _previewOnSwipe = true;
  bool _fullscreenMenuButton = true;
  bool _hideCommentsButton = false;
  bool _pullToClose = true;
  bool _dataSaverMode = false;
  bool _disableShareOptions = false;

  // Getters
  bool get alwaysExpandTags => _alwaysExpandTags;
  bool get alwaysExpandDescription => _alwaysExpandDescription;
  bool get showBackButton => _showBackButton;
  bool get loadHighResImages => _loadHighResImages;
  bool get edgeNavigation => _edgeNavigation;
  bool get keepScreenOn => _keepScreenOn;
  bool get hideStatusBar => _hideStatusBar;
  bool get hideNavigationBar => _hideNavigationBar;
  String get defaultVideoQuality => _defaultVideoQuality;
  String get defaultVideoFormat => _defaultVideoFormat;
  bool get muteVideos => _muteVideos;
  bool get landscapeFullscreenVideos => _landscapeFullscreenVideos;
  bool get fullscreenVideos => _fullscreenVideos;
  bool get voteOnFavorite => _voteOnFavorite;
  bool get voteOnDownload => _voteOnDownload;
  bool get favoriteOnDownload => _favoriteOnDownload;
  bool get holdToUnfavorite => _holdToUnfavorite;
  bool get hidePostScore => _hidePostScore;
  bool get previewOnSwipe => _previewOnSwipe;
  bool get fullscreenMenuButton => _fullscreenMenuButton;
  bool get hideCommentsButton => _hideCommentsButton;
  bool get pullToClose => _pullToClose;
  bool get dataSaverMode => _dataSaverMode;
  bool get disableShareOptions => _disableShareOptions;

  /// Initialize the service
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _alwaysExpandTags = prefs.getBool('post_always_expand_tags') ?? true;
    _alwaysExpandDescription = prefs.getBool('post_always_expand_description') ?? true;
    _showBackButton = prefs.getBool('post_show_back_button') ?? true;
    _loadHighResImages = prefs.getBool('post_load_high_res_images') ?? true;
    _edgeNavigation = prefs.getBool('post_edge_navigation') ?? true;
    _keepScreenOn = prefs.getBool('post_keep_screen_on') ?? false;
    _hideStatusBar = prefs.getBool('post_hide_status_bar') ?? false;
    _hideNavigationBar = prefs.getBool('post_hide_navigation_bar') ?? false;
    _defaultVideoQuality = prefs.getString('post_default_video_quality') ?? '720p';
    _defaultVideoFormat = prefs.getString('post_default_video_format') ?? 'mp4';
    _muteVideos = prefs.getBool('post_mute_videos') ?? false;
    _landscapeFullscreenVideos = prefs.getBool('post_landscape_fullscreen_videos') ?? false;
    _fullscreenVideos = prefs.getBool('post_fullscreen_videos') ?? true;
    _voteOnFavorite = prefs.getBool('post_vote_on_favorite') ?? false;
    _voteOnDownload = prefs.getBool('post_vote_on_download') ?? false;
    _favoriteOnDownload = prefs.getBool('post_favorite_on_download') ?? false;
    _holdToUnfavorite = prefs.getBool('post_hold_to_unfavorite') ?? false;
    _hidePostScore = prefs.getBool('post_hide_post_score') ?? false;
    _previewOnSwipe = prefs.getBool('post_preview_on_swipe') ?? true;
    _fullscreenMenuButton = prefs.getBool('post_fullscreen_menu_button') ?? true;
    _hideCommentsButton = prefs.getBool('post_hide_comments_button') ?? false;
    _pullToClose = prefs.getBool('post_pull_to_close') ?? true;
    _dataSaverMode = prefs.getBool('post_data_saver_mode') ?? false;
    _disableShareOptions = prefs.getBool('post_disable_share_options') ?? false;
    notifyListeners();
  }

  // Setters
  Future<void> setAlwaysExpandTags(bool value) async {
    _alwaysExpandTags = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_always_expand_tags', value);
    notifyListeners();
  }

  Future<void> setAlwaysExpandDescription(bool value) async {
    _alwaysExpandDescription = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_always_expand_description', value);
    notifyListeners();
  }

  Future<void> setShowBackButton(bool value) async {
    _showBackButton = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_show_back_button', value);
    notifyListeners();
  }

  Future<void> setLoadHighResImages(bool value) async {
    _loadHighResImages = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_load_high_res_images', value);
    notifyListeners();
  }

  Future<void> setEdgeNavigation(bool value) async {
    _edgeNavigation = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_edge_navigation', value);
    notifyListeners();
  }

  Future<void> setKeepScreenOn(bool value) async {
    _keepScreenOn = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_keep_screen_on', value);
    notifyListeners();
  }

  Future<void> setHideStatusBar(bool value) async {
    _hideStatusBar = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_hide_status_bar', value);
    notifyListeners();
  }

  Future<void> setHideNavigationBar(bool value) async {
    _hideNavigationBar = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_hide_navigation_bar', value);
    notifyListeners();
  }

  Future<void> setDefaultVideoQuality(String value) async {
    _defaultVideoQuality = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('post_default_video_quality', value);
    notifyListeners();
  }

  Future<void> setDefaultVideoFormat(String value) async {
    _defaultVideoFormat = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('post_default_video_format', value);
    notifyListeners();
  }

  Future<void> setMuteVideos(bool value) async {
    _muteVideos = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_mute_videos', value);
    notifyListeners();
  }

  Future<void> setLandscapeFullscreenVideos(bool value) async {
    _landscapeFullscreenVideos = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_landscape_fullscreen_videos', value);
    notifyListeners();
  }

  Future<void> setFullscreenVideos(bool value) async {
    _fullscreenVideos = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_fullscreen_videos', value);
    notifyListeners();
  }

  Future<void> setVoteOnFavorite(bool value) async {
    _voteOnFavorite = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_vote_on_favorite', value);
    notifyListeners();
  }

  Future<void> setVoteOnDownload(bool value) async {
    _voteOnDownload = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_vote_on_download', value);
    notifyListeners();
  }

  Future<void> setFavoriteOnDownload(bool value) async {
    _favoriteOnDownload = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_favorite_on_download', value);
    notifyListeners();
  }

  Future<void> setHoldToUnfavorite(bool value) async {
    _holdToUnfavorite = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_hold_to_unfavorite', value);
    notifyListeners();
  }

  Future<void> setHidePostScore(bool value) async {
    _hidePostScore = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_hide_post_score', value);
    notifyListeners();
  }

  Future<void> setPreviewOnSwipe(bool value) async {
    _previewOnSwipe = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_preview_on_swipe', value);
    notifyListeners();
  }

  Future<void> setFullscreenMenuButton(bool value) async {
    _fullscreenMenuButton = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_fullscreen_menu_button', value);
    notifyListeners();
  }

  Future<void> setHideCommentsButton(bool value) async {
    _hideCommentsButton = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_hide_comments_button', value);
    notifyListeners();
  }

  Future<void> setPullToClose(bool value) async {
    _pullToClose = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_pull_to_close', value);
    notifyListeners();
  }

  Future<void> setDataSaverMode(bool value) async {
    _dataSaverMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_data_saver_mode', value);
    notifyListeners();
  }

  Future<void> setDisableShareOptions(bool value) async {
    _disableShareOptions = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('post_disable_share_options', value);
    notifyListeners();
  }

  /// Get the best video URL based on quality preference
  String? getPreferredVideoUrl({
    required String? originalUrl,
    required String? sample720Url,
    required String? sample480Url,
    required String fileExt,
  }) {
    // If preferred format doesn't match, try to find alternate
    // e621 provides webm and sometimes mp4 alternatives
    
    switch (_defaultVideoQuality) {
      case 'original':
        return originalUrl;
      case '480p':
        return sample480Url ?? sample720Url ?? originalUrl;
      case '720p':
      default:
        return sample720Url ?? originalUrl;
    }
  }
}
