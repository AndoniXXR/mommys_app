/// ===========================================================================
/// MOMMY'S PLACE - Main Application Entry Point
/// ===========================================================================
/// 
/// This is the main entry point for the Mommy's Place app, a Flutter-based
/// client for e621/e926 image board APIs.
/// 
/// Features:
/// - Multi-language support (EN, ES, DE, FR)
/// - Dark/Light theme support with Material 3
/// - Privacy/Security features (lock screen, PIN protection)
/// - Video playback with WebM/VP9 support via FFmpeg (fvp)
/// - Offline downloads support
/// - Customizable grid and post viewing
/// 
/// Author: AndoniXXR
/// Version: 1.1
/// ===========================================================================

import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'views/home_view.dart';
import 'views/security/lock_screen_view.dart';
import 'providers/language_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/settings_provider.dart';
import 'services/privacy_service.dart';
import 'services/search_tags_service.dart';
import 'services/grid_customization_service.dart';
import 'services/post_view_service.dart';
import 'services/storage_service.dart';
import 'services/ads_service.dart';
import 'services/proxy_service.dart';

// ===========================================================================
// GLOBAL SERVICE INSTANCES
// ===========================================================================
// These are singleton instances accessible throughout the app via main.dart import

/// Handles multi-language translations (EN, ES, DE, FR)
final languageProvider = LanguageProvider();

/// Manages theme mode (light/dark/system)
final themeProvider = ThemeProvider();

/// General settings provider for app-wide preferences
final settingsProvider = SettingsProvider();

/// Privacy & security service (lock screen, PIN, biometrics)
final privacyService = PrivacyService();

/// Search history, suggestions, and saved searches management
final searchTagsService = SearchTagsService();

/// Grid layout customization (columns, statistics, info buttons)
final gridCustomizationService = GridCustomizationService();

/// Post viewing preferences (video autoplay, mute, quality)
final postViewService = PostViewService();

/// Local storage management for downloads and cache
final storageService = StorageService();

/// Advertisement service configuration
final adsService = AdsService();

/// Proxy configuration for network requests
final proxyService = ProxyService();

// ===========================================================================
// MAIN FUNCTION
// ===========================================================================
void main() async {
  // Ensure Flutter bindings are initialized before any async operations
  WidgetsFlutterBinding.ensureInitialized();
  
  // Register fvp (Flutter Video Player) for all platforms
  // This enables WebM/VP9 video codec support via FFmpeg backend
  fvp.registerWith();
  
  // Initialize Flutter Downloader for background file downloads
  await FlutterDownloader.initialize(
    debug: true,      // Enable debug logging
    ignoreSsl: true,  // Allow self-signed certificates
  );
  
  // Initialize all services in sequence
  await languageProvider.init();         // Load saved language preference
  await themeProvider.init();            // Load saved theme preference
  await privacyService.init();           // Load privacy settings & check lock state
  await searchTagsService.init();        // Load search history & saved searches
  await gridCustomizationService.init(); // Load grid layout preferences
  await postViewService.init();          // Load post viewing preferences
  await storageService.init();           // Initialize storage paths
  await adsService.init();               // Initialize ad configuration
  await proxyService.init();             // Load proxy settings
  
  // Launch the app
  runApp(const MyApp());
}

// ===========================================================================
// ROOT APP WIDGET
// ===========================================================================
/// The root widget of the application.
/// 
/// Handles:
/// - App lifecycle events (pause/resume for privacy)
/// - Theme and language changes via ListenableBuilder
/// - Lock screen display when privacy is enabled
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Register as lifecycle observer to detect app pause/resume
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    // Clean up lifecycle observer
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Called when app lifecycle state changes (background/foreground)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      // App went to background - trigger privacy lock if enabled
      privacyService.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      // App came to foreground
      privacyService.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder rebuilds when any of the providers change
    return ListenableBuilder(
      listenable: Listenable.merge([languageProvider, themeProvider, settingsProvider, privacyService]),
      builder: (context, child) {
        return MaterialApp(
          title: 'App621',
          themeMode: themeProvider.themeMode,
          
          // Light theme configuration
          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: Colors.white,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
          ),
          
          // Dark theme configuration
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF121212),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1E1E1E),
              foregroundColor: Colors.white,
            ),
          ),
          home: privacyService.shouldShowLockScreen()
              ? LockScreenView(onUnlocked: () => privacyService.unlockApp())
              : const HomeView(),
        );
      },
    );
  }
}
