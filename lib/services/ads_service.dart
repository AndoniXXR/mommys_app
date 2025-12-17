import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdsService extends ChangeNotifier {
  static final AdsService _instance = AdsService._internal();
  factory AdsService() => _instance;
  AdsService._internal();

  // Settings with defaults (all disabled by default)
  bool _bannerAdsInGrid = false;
  bool _bannerAdsAbovePosts = false;
  bool _interstitialAdsEnabled = false;
  bool _hasUserConsent = false;
  int _postViewCount = 0;
  static const int _interstitialFrequency = 5; // Show interstitial every X posts

  // Getters
  bool get bannerAdsInGrid => _bannerAdsInGrid && _hasUserConsent;
  bool get bannerAdsAbovePosts => _bannerAdsAbovePosts && _hasUserConsent;
  bool get interstitialAdsEnabled => _interstitialAdsEnabled && _hasUserConsent;
  bool get hasUserConsent => _hasUserConsent;
  
  // Raw getters (for settings UI)
  bool get bannerAdsInGridRaw => _bannerAdsInGrid;
  bool get bannerAdsAbovePostsRaw => _bannerAdsAbovePosts;
  bool get interstitialAdsEnabledRaw => _interstitialAdsEnabled;

  /// Initialize the service
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _bannerAdsInGrid = prefs.getBool('ads_banner_in_grid') ?? false;
    _bannerAdsAbovePosts = prefs.getBool('ads_banner_above_posts') ?? false;
    _interstitialAdsEnabled = prefs.getBool('ads_interstitial_enabled') ?? false;
    _hasUserConsent = prefs.getBool('ads_user_consent') ?? false;
    _postViewCount = prefs.getInt('ads_post_view_count') ?? 0;
    notifyListeners();
  }

  // Setters
  Future<void> setBannerAdsInGrid(bool value) async {
    _bannerAdsInGrid = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ads_banner_in_grid', value);
    notifyListeners();
  }

  Future<void> setBannerAdsAbovePosts(bool value) async {
    _bannerAdsAbovePosts = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ads_banner_above_posts', value);
    notifyListeners();
  }

  Future<void> setInterstitialAdsEnabled(bool value) async {
    _interstitialAdsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ads_interstitial_enabled', value);
    notifyListeners();
  }

  Future<void> setUserConsent(bool value) async {
    _hasUserConsent = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ads_user_consent', value);
    notifyListeners();
  }

  /// Call this when user returns from viewing a post
  /// Returns true if an interstitial ad should be shown
  Future<bool> onPostViewComplete() async {
    if (!interstitialAdsEnabled) return false;
    
    _postViewCount++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ads_post_view_count', _postViewCount);
    
    // Show interstitial every X posts
    if (_postViewCount >= _interstitialFrequency) {
      _postViewCount = 0;
      await prefs.setInt('ads_post_view_count', 0);
      return true;
    }
    
    return false;
  }

  /// Reset post view counter
  Future<void> resetPostViewCount() async {
    _postViewCount = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ads_post_view_count', 0);
  }

  /// Build a placeholder banner ad widget
  /// In a real implementation, this would return an actual ad widget
  Widget buildBannerAd({double height = 50}) {
    if (!_hasUserConsent) return const SizedBox.shrink();
    
    return Container(
      height: height,
      width: double.infinity,
      color: Colors.grey[300],
      child: const Center(
        child: Text(
          'Ad Placeholder',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ),
    );
  }

  /// Show interstitial ad placeholder
  /// In a real implementation, this would show an actual interstitial ad
  Future<void> showInterstitialAd(BuildContext context) async {
    if (!interstitialAdsEnabled) return;
    
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 250,
              width: double.infinity,
              color: Colors.grey[300],
              child: const Center(
                child: Text(
                  'Interstitial Ad Placeholder',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Ad will close in a moment...'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
