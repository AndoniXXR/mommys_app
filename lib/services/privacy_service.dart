/// ===========================================================================
/// PRIVACY SERVICE - Security & Privacy Features Management
/// ===========================================================================
/// 
/// This service manages all privacy and security features including:
/// 
/// SECURITY:
/// - PIN lock on app launch
/// - Biometric authentication (fingerprint/face)
/// - Auto-lock when app goes to background
/// - Instant lock when leaving app
/// 
/// PRIVACY:
/// - Hide app in task switcher (blank preview)
/// - App disguise feature
/// - Screen capture protection
/// 
/// ANALYTICS & CRASH REPORTS:
/// - Crash reporting configuration
/// - Analytics data sharing settings
/// - Data anonymization options
/// 
/// Uses ChangeNotifier for reactive UI updates.
/// ===========================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:screen_protector/screen_protector.dart';

/// Service for managing app privacy, security, and lock features
/// Singleton pattern - use PrivacyService() to get the instance
class PrivacyService extends ChangeNotifier {
  // Singleton implementation
  static final PrivacyService _instance = PrivacyService._internal();
  factory PrivacyService() => _instance;
  PrivacyService._internal();

  /// Local authentication service for biometrics
  final LocalAuthentication _localAuth = LocalAuthentication();

  // ===========================================================================
  // PRIVACY SETTINGS
  // ===========================================================================
  
  /// Hide app preview in task switcher (shows blank)
  bool _hideInTaskSwitcher = false;
  
  /// Disguise the app as something else
  bool _disguiseApp = false;
  
  /// Start app in saved searches instead of main grid
  bool _startInSavedSearches = false;
  
  /// Require PIN on every app launch
  bool _pinOnLaunch = false;
  
  /// Allow biometric authentication (fingerprint/face)
  bool _enableBiometrics = false;
  
  /// Lock immediately when leaving app
  bool _instantAutoLock = false;
  
  /// Lock when app goes to background
  bool _backgroundAutoLock = false;

  // ===========================================================================
  // CRASH REPORTS SETTINGS
  // ===========================================================================
  
  /// Enable crash report collection
  bool _crashReportsEnabled = false;
  
  /// Include logs in crash reports
  bool _includeLogs = true;
  
  /// Include device info in crash reports
  bool _includeDeviceInfo = true;
  
  /// Include screenshots in crash reports
  bool _includeScreenshots = false;
  
  /// Automatically send crash reports without prompting
  bool _autoSendCrashReports = false;

  // ===========================================================================
  // ANALYTICS SETTINGS
  // ===========================================================================
  
  /// Enable analytics data collection
  bool _analyticsEnabled = false;
  
  /// Share app usage data
  bool _shareUsageData = false;
  
  /// Share search queries (anonymized)
  bool _shareSearchQueries = false;
  
  /// Share performance metrics
  bool _sharePerformanceData = true;
  
  /// Anonymize all collected data
  bool _anonymizeData = true;

  // ===========================================================================
  // LOCK STATE
  // ===========================================================================
  
  /// Whether the app is currently locked
  bool _isLocked = false;
  
  /// Whether the app is currently in background
  bool _isInBackground = false;

  // ===========================================================================
  // GETTERS
  // ===========================================================================
  
  bool get hideInTaskSwitcher => _hideInTaskSwitcher;
  bool get disguiseApp => _disguiseApp;
  bool get startInSavedSearches => _startInSavedSearches;
  bool get pinOnLaunch => _pinOnLaunch;
  bool get enableBiometrics => _enableBiometrics;
  bool get instantAutoLock => _instantAutoLock;
  bool get backgroundAutoLock => _backgroundAutoLock;
  bool get isLocked => _isLocked;

  // Crash Reports getters
  bool get crashReportsEnabled => _crashReportsEnabled;
  bool get includeLogs => _includeLogs;
  bool get includeDeviceInfo => _includeDeviceInfo;
  bool get includeScreenshots => _includeScreenshots;
  bool get autoSendCrashReports => _autoSendCrashReports;

  // Analytics getters
  bool get analyticsEnabled => _analyticsEnabled;
  bool get shareUsageData => _shareUsageData;
  bool get shareSearchQueries => _shareSearchQueries;
  bool get sharePerformanceData => _sharePerformanceData;
  bool get anonymizeData => _anonymizeData;

  /// Initialize the privacy service and load settings
  Future<void> init() async {
    await _loadSettings();
    await _applySettings();
  }

  /// Load all privacy settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _hideInTaskSwitcher = prefs.getBool('hide_in_task_switcher') ?? false;
    _disguiseApp = prefs.getBool('disguise_app') ?? false;
    _startInSavedSearches = prefs.getBool('start_in_saved_searches') ?? false;
    _pinOnLaunch = prefs.getBool('pin_on_launch') ?? false;
    _enableBiometrics = prefs.getBool('enable_biometrics') ?? false;
    _instantAutoLock = prefs.getBool('instant_auto_lock') ?? false;
    _backgroundAutoLock = prefs.getBool('background_auto_lock') ?? false;

    // Crash Reports settings
    _crashReportsEnabled = prefs.getBool('crash_reports_enabled') ?? false;
    _includeLogs = prefs.getBool('crash_include_logs') ?? true;
    _includeDeviceInfo = prefs.getBool('crash_include_device_info') ?? true;
    _includeScreenshots = prefs.getBool('crash_include_screenshots') ?? false;
    _autoSendCrashReports = prefs.getBool('crash_auto_send') ?? false;

    // Analytics settings
    _analyticsEnabled = prefs.getBool('analytics_enabled') ?? false;
    _shareUsageData = prefs.getBool('analytics_share_usage') ?? false;
    _shareSearchQueries = prefs.getBool('analytics_share_searches') ?? false;
    _sharePerformanceData = prefs.getBool('analytics_share_performance') ?? true;
    _anonymizeData = prefs.getBool('analytics_anonymize') ?? true;
    
    // If PIN on launch is enabled, start locked
    if (_pinOnLaunch || _enableBiometrics) {
      _isLocked = true;
    }
    
    notifyListeners();
  }

  /// Apply current settings to the system
  Future<void> _applySettings() async {
    // Apply hide in task switcher
    await _applyHideInTaskSwitcher();
  }

  /// Hide app content in task switcher (recent apps)
  Future<void> _applyHideInTaskSwitcher() async {
    try {
      if (_hideInTaskSwitcher) {
        await ScreenProtector.protectDataLeakageWithBlur();
      } else {
        await ScreenProtector.protectDataLeakageWithBlurOff();
      }
    } catch (e) {
      print('Error applying hide in task switcher: $e');
    }
  }

  /// Set hide in task switcher setting
  Future<void> setHideInTaskSwitcher(bool value) async {
    _hideInTaskSwitcher = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hide_in_task_switcher', value);
    await _applyHideInTaskSwitcher();
    notifyListeners();
  }

  /// Set disguise app setting (changes app icon/name - placeholder for now)
  Future<void> setDisguiseApp(bool value) async {
    _disguiseApp = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('disguise_app', value);
    // Note: Changing app icon dynamically requires platform-specific implementation
    // This is a placeholder - full implementation would require native code
    notifyListeners();
  }

  /// Set start in saved searches setting
  Future<void> setStartInSavedSearches(bool value) async {
    _startInSavedSearches = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('start_in_saved_searches', value);
    notifyListeners();
  }

  /// Set PIN on launch setting
  Future<void> setPinOnLaunch(bool value) async {
    _pinOnLaunch = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pin_on_launch', value);
    notifyListeners();
  }

  /// Set biometrics setting
  Future<void> setEnableBiometrics(bool value) async {
    if (value) {
      // Check if biometrics is available before enabling
      final canAuthenticate = await canUseBiometrics();
      if (!canAuthenticate) {
        return; // Don't enable if not available
      }
    }
    _enableBiometrics = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enable_biometrics', value);
    notifyListeners();
  }

  /// Set instant auto lock setting
  Future<void> setInstantAutoLock(bool value) async {
    _instantAutoLock = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('instant_auto_lock', value);
    notifyListeners();
  }

  /// Set background auto lock setting
  Future<void> setBackgroundAutoLock(bool value) async {
    _backgroundAutoLock = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('background_auto_lock', value);
    notifyListeners();
  }

  /// Check if biometrics is available on this device
  Future<bool> canUseBiometrics() async {
    try {
      final canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final canAuthenticate = canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();
      return canAuthenticate;
    } catch (e) {
      print('Error checking biometrics: $e');
      return false;
    }
  }

  /// Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      print('Error getting available biometrics: $e');
      return [];
    }
  }

  /// Authenticate with biometrics
  Future<bool> authenticateWithBiometrics({String reason = 'Autentícate para acceder a la app'}) async {
    try {
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allow PIN/pattern as fallback
        ),
      );
      if (didAuthenticate) {
        _isLocked = false;
        notifyListeners();
      }
      return didAuthenticate;
    } catch (e) {
      print('Error authenticating: $e');
      return false;
    }
  }

  /// Lock the app
  void lockApp() {
    if (_pinOnLaunch || _enableBiometrics) {
      _isLocked = true;
      notifyListeners();
    }
  }

  /// Unlock the app (after successful authentication)
  void unlockApp() {
    _isLocked = false;
    notifyListeners();
  }

  /// Called when app goes to background
  void onAppPaused() {
    _isInBackground = true;
    if (_backgroundAutoLock || _instantAutoLock) {
      lockApp();
    }
  }

  /// Called when app comes to foreground
  void onAppResumed() {
    _isInBackground = false;
    // Lock state is already set by onAppPaused if needed
  }

  /// Check if app should show lock screen
  bool shouldShowLockScreen() {
    return _isLocked && (_pinOnLaunch || _enableBiometrics);
  }

  // ========== Crash Reports Methods ==========

  /// Set crash reports enabled
  Future<void> setCrashReportsEnabled(bool value) async {
    _crashReportsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('crash_reports_enabled', value);
    notifyListeners();
  }

  /// Set include logs in crash reports
  Future<void> setIncludeLogs(bool value) async {
    _includeLogs = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('crash_include_logs', value);
    notifyListeners();
  }

  /// Set include device info in crash reports
  Future<void> setIncludeDeviceInfo(bool value) async {
    _includeDeviceInfo = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('crash_include_device_info', value);
    notifyListeners();
  }

  /// Set include screenshots in crash reports
  Future<void> setIncludeScreenshots(bool value) async {
    _includeScreenshots = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('crash_include_screenshots', value);
    notifyListeners();
  }

  /// Set auto send crash reports
  Future<void> setAutoSendCrashReports(bool value) async {
    _autoSendCrashReports = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('crash_auto_send', value);
    notifyListeners();
  }

  // ========== Analytics Methods ==========

  /// Set analytics enabled
  Future<void> setAnalyticsEnabled(bool value) async {
    _analyticsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_enabled', value);
    notifyListeners();
  }

  /// Set share usage data
  Future<void> setShareUsageData(bool value) async {
    _shareUsageData = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_share_usage', value);
    notifyListeners();
  }

  /// Set share search queries
  Future<void> setShareSearchQueries(bool value) async {
    _shareSearchQueries = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_share_searches', value);
    notifyListeners();
  }

  /// Set share performance data
  Future<void> setSharePerformanceData(bool value) async {
    _sharePerformanceData = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_share_performance', value);
    notifyListeners();
  }

  /// Set anonymize data
  Future<void> setAnonymizeData(bool value) async {
    _anonymizeData = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_anonymize', value);
    notifyListeners();
  }
}
