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

final languageProvider = LanguageProvider();
final themeProvider = ThemeProvider();
final settingsProvider = SettingsProvider();
final privacyService = PrivacyService();
final searchTagsService = SearchTagsService();
final gridCustomizationService = GridCustomizationService();
final postViewService = PostViewService();
final storageService = StorageService();
final adsService = AdsService();
final proxyService = ProxyService();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Register fvp for all platforms - enables WebM/VP9 support via FFmpeg
  fvp.registerWith();
  
  await FlutterDownloader.initialize(
    debug: true,
    ignoreSsl: true,
  );
  await languageProvider.init();
  await themeProvider.init();
  await privacyService.init();
  await searchTagsService.init();
  await gridCustomizationService.init();
  await postViewService.init();
  await storageService.init();
  await adsService.init();
  await proxyService.init();
  
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      privacyService.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      privacyService.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([languageProvider, themeProvider, settingsProvider, privacyService]),
      builder: (context, child) {
        return MaterialApp(
          title: 'App621',
          themeMode: themeProvider.themeMode,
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
