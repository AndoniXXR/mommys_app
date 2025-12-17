/// ===========================================================================
/// HOME VIEW - Main Screen of the Application
/// ===========================================================================
/// 
/// This is the main screen of the app, displaying a paginated grid of posts
/// from e621/e926 API. Features include:
/// 
/// - Infinite scroll with page-based navigation
/// - Tag search with autocomplete suggestions
/// - Search history and saved searches
/// - Filter options (rating, score, etc.)
/// - Selection mode for bulk downloads
/// - Quick access to user profile, settings, and other features
/// 
/// The view uses PageView for horizontal page swiping and includes
/// a collapsible bottom navigation bar for page controls.
/// ===========================================================================

import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../services/api_service.dart';
import '../services/filter_service.dart';
import '../services/storage_service.dart';
import '../models/post.dart';
import 'settings_view.dart';
import 'post_grid_page.dart';
import 'user_profile_view.dart';
import 'login_view.dart';
import 'saved_searches_view.dart';
import 'single_post_view.dart';
import 'browse/browse_tags_view.dart';
import 'browse/browse_pools_view.dart';
import 'browse/browse_artists_view.dart';
import 'browse/browse_comments_view.dart';
import 'browse/browse_sets_view.dart';
import 'browse/browse_wiki_view.dart';
import 'browse/browse_blips_view.dart';
import 'browse/browse_users_view.dart';
import 'about/news_view.dart';
import 'about/help_view.dart';
import 'about/about_app_view.dart';
import 'about/changelog_view.dart';
import 'about/licenses_view.dart';
import 'downloads/downloads_queue_view.dart';
import 'followed/followed_tags_posts_view.dart';
import 'donate/donate_view.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart'; // Access languageProvider

/// Main home screen widget that displays the post grid and navigation
class HomeView extends StatefulWidget {
  /// Optional search query to apply on load
  final String? activeSearch;
  
  /// Optional initial text for the search input field
  final String? initialInput;
  
  const HomeView({super.key, this.activeSearch, this.initialInput});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  // ===========================================================================
  // CONTROLLERS & FOCUS NODES
  // ===========================================================================
  
  /// Controller for the search text input field
  final TextEditingController _searchController = TextEditingController();
  
  /// Controller for horizontal page swiping between result pages
  /// keepPage: true mantiene la posición cuando se reconstruye
  /// viewportFraction: 1.0 ocupa toda la pantalla pero permite pre-renderizar
  final PageController _pageController = PageController(
    keepPage: true,
    viewportFraction: 1.0,
  );
  
  /// Focus node for search field to control keyboard and suggestions
  final FocusNode _searchFocusNode = FocusNode();
  
  // ===========================================================================
  // STATE VARIABLES
  // ===========================================================================
  
  /// Current active search query (tags being searched)
  String _currentSearch = "";
  
  /// Last text entered in search field (for autocomplete)
  String _lastInputText = "";
  
  /// Current page number in pagination
  int _currentPage = 1;
  
  /// Whether the bottom navigation bar is visible
  bool _isBottomBarVisible = true;
  
  /// Whether the search field has text (for showing clear button)
  bool _hasSearchText = false;
  
  /// Timer for auto-showing bottom bar after scroll stops
  Timer? _showTimer;
  
  /// Service for managing search filters (rating, score, etc.)
  final FilterService _filterService = FilterService();
  
  /// Counter to force grid refresh when needed
  int _refreshId = 0;
  
  /// Current logged-in username (null if not logged in)
  String? _username;
  
  // ===========================================================================
  // AUTOCOMPLETE OPTIMIZATION
  // ===========================================================================
  
  /// Debounce timer for API calls while typing
  Timer? _debounceTimer;
  
  /// Cache for tag suggestions to reduce API calls
  final Map<String, List<String>> _suggestionCache = {};
  
  /// Pending request tracker to cancel outdated requests
  int _pendingRequestId = 0;
  
  /// Last query that triggered an API call
  String _lastApiQuery = '';
  
  // ===========================================================================
  // SELECTION MODE (Bulk Downloads)
  // ===========================================================================
  
  /// Whether multi-select mode is active
  bool _isSelectionMode = false;
  
  /// Set of currently selected post IDs
  final Set<int> _selectedPostIds = {};
  
  /// Map of all loaded posts (for accessing selected posts data)
  final Map<int, Post> _allLoadedPosts = {};

  @override
  void initState() {
    super.initState();
    // Initialize search with provided values or defaults
    _currentSearch = widget.activeSearch ?? "";
    _searchController.text = widget.initialInput ?? _currentSearch;
    _lastInputText = _searchController.text;
    _hasSearchText = _searchController.text.isNotEmpty;
    
    // Listener para detectar cambios en el texto (desde teclado, historial, tags, etc.)
    _searchController.addListener(_onSearchTextChanged);
    
    _loadFilters();
    _loadUser();
    _loadLastSearch();
  }
  
  /// Callback para cuando el texto del buscador cambia
  void _onSearchTextChanged() {
    final hasText = _searchController.text.isNotEmpty;
    if (_hasSearchText != hasText) {
      setState(() {
        _hasSearchText = hasText;
      });
    }
  }

  /// Load the last search query if the setting is enabled
  Future<void> _loadLastSearch() async {
    // If last search on app open is enabled and no active search provided
    if (searchTagsService.lastSearchOnAppOpen && 
        widget.activeSearch == null && 
        searchTagsService.lastSearch != null &&
        searchTagsService.lastSearch!.isNotEmpty) {
      setState(() {
        _currentSearch = searchTagsService.lastSearch!;
        _searchController.text = searchTagsService.lastSearch!;
        _lastInputText = searchTagsService.lastSearch!;
      });
    }
  }

  /// Load the current logged-in user from preferences
  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _username = prefs.getString('username');
    });
  }

  Future<void> _loadFilters() async {
    await _filterService.load();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchTextChanged);
    _pageController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _showTimer?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _handleScroll(ScrollNotification notification) {
    // Cerrar sugerencias al hacer scroll
    if (_searchFocusNode.hasFocus) {
      _searchFocusNode.unfocus();
    }
    
    if (notification.metrics.axis == Axis.vertical) {
      if (notification is UserScrollNotification) {
        if (notification.direction == ScrollDirection.reverse) {
          if (_isBottomBarVisible) {
            setState(() => _isBottomBarVisible = false);
          }
          _startShowTimer();
        } else if (notification.direction == ScrollDirection.forward) {
          if (!_isBottomBarVisible) {
            setState(() => _isBottomBarVisible = true);
          }
          _showTimer?.cancel();
        }
      }
    }
  }
  
  void _dismissSuggestions() {
    if (_searchFocusNode.hasFocus) {
      _searchFocusNode.unfocus();
    }
  }
  
  // Selection mode methods
  void _enterSelectionMode(Post post) {
    setState(() {
      _isSelectionMode = true;
      _selectedPostIds.add(post.id);
    });
  }
  
  void _togglePostSelection(Post post) {
    setState(() {
      if (_selectedPostIds.contains(post.id)) {
        _selectedPostIds.remove(post.id);
        if (_selectedPostIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedPostIds.add(post.id);
      }
    });
  }
  
  void _clearSelection() {
    setState(() {
      _selectedPostIds.clear();
      _isSelectionMode = false;
    });
  }
  
  void _selectAllPosts() {
    setState(() {
      for (final post in _allLoadedPosts.values) {
        _selectedPostIds.add(post.id);
      }
    });
  }
  
  Future<void> _downloadSelectedPosts() async {
    if (_selectedPostIds.isEmpty) return;
    
    final apiService = ApiService();
    final storageService = StorageService();
    
    // Request permissions
    bool hasPermission = false;
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        // Android 13+ uses notification permission for download notifications
        var notificationStatus = await Permission.notification.status;
        if (!notificationStatus.isGranted) {
          notificationStatus = await Permission.notification.request();
        }
        // On Android 13+ we don't need storage permission for downloads folder
        hasPermission = true;
      } else {
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          status = await Permission.storage.request();
        }
        hasPermission = status.isGranted;
      }
    } else {
      hasPermission = true;
    }
    
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('permission_denied'))),
        );
      }
      return;
    }
    
    // Show progress dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Text('${languageProvider.translate('downloading')} ${_selectedPostIds.length} posts...'),
          ],
        ),
      ),
    );
    
    try {
      // Get download directory
      Directory? directory;
      if (storageService.useCustomLocation && storageService.customDownloadPath.isNotEmpty) {
        directory = Directory(storageService.customDownloadPath);
        if (!await directory.exists()) {
          await directory.create(recursive: true);
        }
      } else {
        if (Platform.isAndroid) {
          directory = Directory('/storage/emulated/0/Download');
          if (!await directory.exists()) {
            directory = await getExternalStorageDirectory();
          }
        } else {
          directory = await getApplicationDocumentsDirectory();
        }
      }
      
      if (directory == null) {
        throw Exception('Could not get download directory');
      }
      
      // Download each selected post
      int downloadedCount = 0;
      for (final postId in _selectedPostIds) {
        final post = _allLoadedPosts[postId];
        if (post != null && post.file.url != null) {
          final ext = post.file.ext ?? 'jpg';
          String generatedName = storageService.generateFilename(post.toJson());
          final prefix = storageService.getFilenamePrefix();
          
          // Handle subfolders in template
          Directory downloadDir = directory;
          if (generatedName.contains('/')) {
            final parts = generatedName.split('/');
            final subfolderPath = parts.sublist(0, parts.length - 1).join('/');
            generatedName = parts.last;
            
            final fullPath = '${directory.path}/$subfolderPath';
            final subDir = Directory(fullPath);
            if (!await subDir.exists()) {
              await subDir.create(recursive: true);
            }
            downloadDir = subDir;
          }
          
          String fileName = '$prefix$generatedName.$ext';
          
          // Check for existing file if overwrite is disabled
          if (!storageService.overwriteDownloads) {
            final existingFile = File('${downloadDir.path}/$fileName');
            if (await existingFile.exists()) {
              final timestamp = DateTime.now().millisecondsSinceEpoch;
              fileName = '$prefix${generatedName}_$timestamp.$ext';
            }
          }
          
          await FlutterDownloader.enqueue(
            url: post.file.url!,
            savedDir: downloadDir.path,
            fileName: fileName,
            showNotification: !storageService.useCustomLocation,
            openFileFromNotification: !storageService.useCustomLocation,
            saveInPublicStorage: !storageService.hideDownloadedPosts,
          );
          downloadedCount++;
        }
      }
      
      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$downloadedCount ${languageProvider.translate('posts_downloaded')}'),
          ),
        );
        _clearSelection();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('download_error')}: $e')),
        );
      }
    }
  }

  Widget _buildSelectionBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        // Clear selection
        InkWell(
          onTap: _clearSelection,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.close, color: Theme.of(context).colorScheme.onSurface),
              Text(
                '${languageProvider.translate('clear')} (${_selectedPostIds.length})',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface, 
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        // Download selected
        InkWell(
          onTap: _selectedPostIds.isNotEmpty ? _downloadSelectedPosts : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.download,
                color: _selectedPostIds.isNotEmpty 
                    ? Theme.of(context).colorScheme.primary 
                    : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              Text(
                languageProvider.translate('download'),
                style: TextStyle(
                  color: _selectedPostIds.isNotEmpty 
                      ? Theme.of(context).colorScheme.primary 
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        // Select all
        InkWell(
          onTap: _selectAllPosts,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.select_all, color: Theme.of(context).colorScheme.onSurface),
              Text(
                languageProvider.translate('select_all'),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface, 
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _startShowTimer() {
    _showTimer?.cancel();
    _showTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && !_isBottomBarVisible) {
        setState(() => _isBottomBarVisible = true);
      }
    });
  }

  void _performSearch(String query) {
    // Save to search history if enabled
    if (query.isNotEmpty) {
      searchTagsService.addToSearchHistory(query);
    }
    
    // Apply search modifiers based on settings
    String finalQuery = query;
    final modifier = searchTagsService.getTagsQueryModifier();
    if (modifier.isNotEmpty && query.isNotEmpty) {
      finalQuery = '$query $modifier';
    }
    
    setState(() {
      _currentSearch = finalQuery;
      _currentPage = 1;
      _refreshId++;
      _pageController.jumpToPage(0);
    });
  }

  void _showGoToMenu() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('go_to')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.auto_stories),
              title: Text(languageProvider.translate('go_to_page')),
              onTap: () {
                Navigator.pop(context);
                _showGoToPageDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.shuffle),
              title: Text(languageProvider.translate('go_to_random_post')),
              onTap: () {
                Navigator.pop(context);
                _showRandomPost();
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_search),
              title: Text(languageProvider.translate('go_to_user')),
              onTap: () {
                Navigator.pop(context);
                _showGoToUserDialog();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
        ],
      ),
    );
  }

  void _showGoToPageDialog() {
    final pageController = TextEditingController();
    // Estimate last page (e621 has millions of posts, ~75 per page)
    const int estimatedLastPage = 100000;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('go_to_page')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(languageProvider.translate('enter_page_to_go')),
            const SizedBox(height: 8),
            Text('${languageProvider.translate('current_page')}: $_currentPage'),
            Text('${languageProvider.translate('last_page')}: ~$estimatedLastPage'),
            const SizedBox(height: 16),
            TextField(
              controller: pageController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: languageProvider.translate('page_number'),
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final page = int.tryParse(pageController.text);
              if (page != null && page > 0) {
                Navigator.pop(context);
                setState(() {
                  _currentPage = page;
                });
                _pageController.jumpToPage(page - 1);
              }
            },
            child: Text(languageProvider.translate('go_to')),
          ),
        ],
      ),
    );
  }

  Future<void> _showRandomPost() async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final apiService = ApiService();
      final randomPost = await apiService.getRandomPost();
      
      if (!mounted) return;
      Navigator.pop(context); // Close loading
      
      if (randomPost != null) {
        // Show popup with post info
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${languageProvider.translate('viewing_random_post')} #${randomPost.id}'),
            duration: const Duration(seconds: 2),
          ),
        );
        
        // Navigate to single post view
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SinglePostView(
              post: randomPost,
              currentSearch: 'order:random',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('error_loading_post'))),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.translate('error_loading_post'))),
      );
    }
  }

  void _showGoToUserDialog() {
    final userController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('go_to_user')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(languageProvider.translate('enter_username_or_id')),
            const SizedBox(height: 16),
            TextField(
              controller: userController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('username_or_id'),
                hintText: languageProvider.translate('username_or_id_hint'),
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final userInput = userController.text.trim();
              if (userInput.isNotEmpty) {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UserProfileView(username: userInput),
                  ),
                );
              }
            },
            child: Text(languageProvider.translate('go_to')),
          ),
        ],
      ),
    );
  }

  void _showAboutMenu() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('about')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.newspaper),
              title: Text(languageProvider.translate('news')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const NewsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.help),
              title: Text(languageProvider.translate('help')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const HelpView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.info),
              title: Text(languageProvider.translate('about')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AboutAppView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.system_update),
              title: Text(languageProvider.translate('check_updates')),
              onTap: () {
                Navigator.pop(context);
                _checkForUpdates();
              },
            ),
            ListTile(
              leading: const Icon(Icons.feedback),
              title: Text(languageProvider.translate('send_feedback')),
              onTap: () {
                Navigator.pop(context);
                _sendFeedback();
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(languageProvider.translate('changelog')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangelogView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.description),
              title: Text(languageProvider.translate('licenses')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const LicensesView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(languageProvider.translate('translate')),
              onTap: () {
                Navigator.pop(context);
                _showTranslateDialog();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
        ],
      ),
    );
  }

  void _checkForUpdates() {
    // Simular búsqueda de actualizaciones
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Buscando actualizaciones...'),
          ],
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pop(context);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(languageProvider.translate('check_updates')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 48),
              const SizedBox(height: 16),
              Text(languageProvider.translate('app_up_to_date')),
              const SizedBox(height: 8),
              Text('${languageProvider.translate('version')}: 1.0.0'),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(languageProvider.translate('ok')),
            ),
          ],
        ),
      );
    });
  }

  void _sendFeedback() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'loona@e621.net',
      queryParameters: {
        'subject': 'App621 Feedback',
        'body': 'App621 v1.0.0\n\n${languageProvider.translate('feedback_body')}\n\n',
      },
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('could_not_open_email'))),
        );
      }
    }
  }

  void _showTranslateDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.translate),
            const SizedBox(width: 12),
            Text(languageProvider.translate('translate')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              languageProvider.translate('translate_help_text'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.email, size: 20),
                  const SizedBox(width: 8),
                  const Text('loona@e621.net'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('close')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              final Uri emailUri = Uri(
                scheme: 'mailto',
                path: 'loona@e621.net',
                queryParameters: {
                  'subject': 'App621 Translation Help',
                },
              );
              if (await canLaunchUrl(emailUri)) {
                await launchUrl(emailUri);
              }
            },
            child: Text(languageProvider.translate('send_email')),
          ),
        ],
      ),
    );
  }

  void _showBrowseMenu() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('browse')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.label),
              title: Text(languageProvider.translate('browse_tags')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseTagsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.list),
              title: Text(languageProvider.translate('browse_pools')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowsePoolsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.brush),
              title: Text(languageProvider.translate('browse_artists')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseArtistsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.comment),
              title: Text(languageProvider.translate('browse_comments')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseCommentsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.collections_bookmark),
              title: Text(languageProvider.translate('browse_sets')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseSetsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: Text(languageProvider.translate('browse_wiki')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseWikiView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble),
              title: Text(languageProvider.translate('browse_blips')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseBlipsView()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: Text(languageProvider.translate('browse_users')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const BrowseUsersView()));
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
        ],
      ),
    );
  }

  void _showAccountMenu() {
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Stack(
        children: [
          // Dismiss on tap outside
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(color: Colors.transparent),
          ),
          Positioned(
            top: kToolbarHeight + MediaQuery.of(context).padding.top + 10,
            right: 10,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              color: Theme.of(context).cardColor,
              child: Container(
                width: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_username != null) ...[
                      _buildAccountMenuItem(Icons.person, languageProvider.translate('my_profile'), () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => UserProfileView(username: _username!)),
                        );
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.favorite, languageProvider.translate('favorites'), () {
                        Navigator.pop(context);
                        final favQuery = 'fav:$_username';
                        _searchController.text = favQuery;
                        _performSearch(favQuery);
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.thumb_up, languageProvider.translate('upvoted_posts'), () {
                        Navigator.pop(context);
                        final votedQuery = 'votedup:$_username';
                        _searchController.text = votedQuery;
                        _performSearch(votedQuery);
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.image, languageProvider.translate('posts'), () {
                        Navigator.pop(context);
                        final userQuery = 'user:$_username';
                        _searchController.text = userQuery;
                        _performSearch(userQuery);
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.comment, languageProvider.translate('comments'), () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${languageProvider.translate('comments')}: ${languageProvider.translate('coming_soon')}')),
                        );
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.mail, languageProvider.translate('dmail'), () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${languageProvider.translate('dmail')}: ${languageProvider.translate('coming_soon')}')),
                        );
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.collections_bookmark, languageProvider.translate('sets'), () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${languageProvider.translate('sets')}: ${languageProvider.translate('coming_soon')}')),
                        );
                      }),
                      Divider(height: 1, color: Theme.of(context).dividerColor),
                      _buildAccountMenuItem(Icons.logout, languageProvider.translate('logout'), () async {
                        Navigator.pop(context);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove('username');
                        await prefs.remove('api_key');
                        setState(() => _username = null);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(languageProvider.translate('session_closed'))),
                          );
                        }
                      }),
                    ] else ...[
                      _buildAccountMenuItem(Icons.login, languageProvider.translate('login'), () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginView()),
                        ).then((_) => _loadUser());
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountMenuItem(IconData icon, String text, VoidCallback onTap) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: colorScheme.onSurface.withOpacity(0.7), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: colorScheme.onSurface, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterMenu() {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => Stack(
        children: [
          Positioned(
            top: kToolbarHeight + MediaQuery.of(context).padding.top + 10,
            right: 10,
            child: Material(
              color: Colors.transparent,
              elevation: 8,
              child: Container(
                width: 300,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: StatefulBuilder(
                  builder: (context, setMenuState) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(languageProvider.translate('classification'), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          _buildCheckbox(languageProvider.translate('show_explicit'), _filterService.showExplicit, (v) {
                            setMenuState(() => _filterService.showExplicit = v);
                            _saveAndReload();
                          }),
                          _buildCheckbox(languageProvider.translate('show_questionable'), _filterService.showQuestionable, (v) {
                            setMenuState(() => _filterService.showQuestionable = v);
                            _saveAndReload();
                          }),
                          _buildCheckbox(languageProvider.translate('show_safe'), _filterService.showSafe, (v) {
                            setMenuState(() => _filterService.showSafe = v);
                            _saveAndReload();
                          }),
                          
                          Divider(color: Theme.of(context).dividerColor, height: 24),
                          Text(languageProvider.translate('post_type'), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          _buildRadio(languageProvider.translate('show_all'), 0, _filterService.postType, (v) {
                            setMenuState(() => _filterService.postType = v!);
                            _saveAndReload();
                          }),
                          _buildRadio(languageProvider.translate('only_images'), 1, _filterService.postType, (v) {
                            setMenuState(() => _filterService.postType = v!);
                            _saveAndReload();
                          }),
                          _buildRadio(languageProvider.translate('only_videos'), 2, _filterService.postType, (v) {
                            setMenuState(() => _filterService.postType = v!);
                            _saveAndReload();
                          }),
                          _buildRadio(languageProvider.translate('only_gifs'), 3, _filterService.postType, (v) {
                            setMenuState(() => _filterService.postType = v!);
                            _saveAndReload();
                          }),

                          Divider(color: Theme.of(context).dividerColor, height: 24),
                          Text(languageProvider.translate('sort_posts'), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          _buildRadio(languageProvider.translate('newest_first'), 0, _filterService.sortOrder, (v) {
                            setMenuState(() => _filterService.sortOrder = v!);
                            _saveAndReload();
                          }),
                          _buildRadio(languageProvider.translate('oldest_first'), 1, _filterService.sortOrder, (v) {
                            setMenuState(() => _filterService.sortOrder = v!);
                            _saveAndReload();
                          }),
                          _buildRadio(languageProvider.translate('highest_score'), 2, _filterService.sortOrder, (v) {
                            setMenuState(() => _filterService.sortOrder = v!);
                            _saveAndReload();
                          }),
                          _buildRadio(languageProvider.translate('most_favorites'), 3, _filterService.sortOrder, (v) {
                            setMenuState(() => _filterService.sortOrder = v!);
                            _saveAndReload();
                          }),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckbox(String title, bool value, Function(bool) onChanged) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(title, style: TextStyle(color: colorScheme.onSurface))),
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                activeColor: Theme.of(context).colorScheme.primary,
                side: BorderSide(color: colorScheme.onSurface.withOpacity(0.54)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadio(String title, int value, int groupValue, Function(int?) onChanged) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(title, style: TextStyle(color: colorScheme.onSurface))),
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: value == groupValue,
                onChanged: (v) => onChanged(value),
                activeColor: Theme.of(context).colorScheme.primary,
                side: BorderSide(color: colorScheme.onSurface.withOpacity(0.54)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveAndReload() {
    _filterService.save();
    setState(() {}); // Rebuild HomeView to update PostGridPage
  }
  
  /// Debounced fetch for background tag updates
  void _debouncedFetchTags(String query) {
    if (_suggestionCache.containsKey(query)) return;
    if (_lastApiQuery == query) return; // Already fetching this
    
    _lastApiQuery = query;
    
    // Fire and forget - don't await
    ApiService().fetchTags(query).then((tags) {
      if (tags.isNotEmpty) {
        _suggestionCache[query] = tags;
      }
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: LayoutBuilder(
          builder: (context, constraints) {
            return RawAutocomplete<Map<String, dynamic>>(
              textEditingController: _searchController,
              focusNode: _searchFocusNode,
              optionsBuilder: (TextEditingValue textEditingValue) async {
                final text = textEditingValue.text;
                
                // Si está vacío, mostrar historial de búsquedas (instantáneo)
                if (text.isEmpty) {
                  final history = searchTagsService.searchHistory.take(15).toList();
                  if (history.isEmpty) {
                    return const Iterable<Map<String, dynamic>>.empty();
                  }
                  return history.map((h) => {'type': 'history', 'value': h}).toList();
                }
                
                final parts = text.split(' ');
                final lastPart = parts.last.toLowerCase().trim();
                
                // Espacio al final o vacío = no mostrar nada
                if (lastPart.isEmpty) {
                  return const Iterable<Map<String, dynamic>>.empty();
                }
                
                // 1. CACHÉ EXACTO - Retorno instantáneo
                if (_suggestionCache.containsKey(lastPart)) {
                  return _suggestionCache[lastPart]!
                      .take(8)
                      .map((t) => {'type': 'tag', 'value': t})
                      .toList();
                }
                
                // 2. FILTRAR DESDE CACHÉ DE PREFIJO - Retorno instantáneo
                List<String>? cachedResults;
                for (int i = lastPart.length - 1; i >= 1; i--) {
                  final prefix = lastPart.substring(0, i);
                  if (_suggestionCache.containsKey(prefix)) {
                    cachedResults = _suggestionCache[prefix]!
                        .where((t) => t.toLowerCase().startsWith(lastPart))
                        .take(8)
                        .toList();
                    break;
                  }
                }
                
                // Si tenemos resultados en caché, mostrarlos y buscar más en background
                if (cachedResults != null && cachedResults.isNotEmpty) {
                  // Disparar búsqueda en background sin esperar
                  _debouncedFetchTags(lastPart);
                  return cachedResults.map((t) => {'type': 'tag', 'value': t}).toList();
                }
                
                // 3. BUSCAR EN API - Solo si no hay nada en caché
                // Usar debounce corto (100ms) para evitar spam
                _debounceTimer?.cancel();
                
                final completer = Completer<List<Map<String, dynamic>>>();
                final requestId = ++_pendingRequestId;
                
                _debounceTimer = Timer(const Duration(milliseconds: 100), () async {
                  if (requestId != _pendingRequestId) {
                    completer.complete([]);
                    return;
                  }
                  
                  try {
                    final tags = await ApiService().fetchTags(lastPart);
                    if (requestId == _pendingRequestId && tags.isNotEmpty) {
                      _suggestionCache[lastPart] = tags;
                    }
                    completer.complete(tags.take(8).map((t) => {'type': 'tag', 'value': t}).toList());
                  } catch (e) {
                    completer.complete([]);
                  }
                });
                
                return completer.future;
              },
              displayStringForOption: (option) => option['value'] as String,
              onSelected: (Map<String, dynamic> selection) {
                final value = selection['value'] as String;
                final type = selection['type'] as String;
                
                if (type == 'history') {
                  // Para historial, reemplazar todo, buscar y cerrar teclado
                  _searchController.text = value;
                  _lastInputText = value;
                  _performSearch(value);
                  FocusScope.of(context).unfocus(); // Cerrar teclado
                } else {
                  // Para tags, agregar al texto actual (no cerrar teclado para seguir escribiendo)
                  final text = _lastInputText;
                  final parts = text.split(' ');
                  if (parts.isNotEmpty) {
                    parts.removeLast();
                  }
                  parts.add(value);
                  final newText = '${parts.join(' ')} ';
                  _searchController.text = newText;
                  _lastInputText = newText;
                  _searchController.selection = TextSelection.fromPosition(
                    TextPosition(offset: newText.length),
                  );
                }
              },
              fieldViewBuilder: (BuildContext context, TextEditingController textEditingController, FocusNode focusNode, VoidCallback onFieldSubmitted) {
                final colorScheme = Theme.of(context).colorScheme;
                return TextField(
                  controller: textEditingController,
                  focusNode: focusNode,
                  decoration: InputDecoration(
                    hintText: languageProvider.translate('search_tags_hint'),
                    border: InputBorder.none,
                    hintStyle: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7)),
                  ),
                  style: TextStyle(color: colorScheme.onSurface),
                  onChanged: (value) {
                    _lastInputText = value;
                  },
                  onSubmitted: (value) {
                    // Solo ejecutar búsqueda con el valor actual
                    // NO llamar onFieldSubmitted() para evitar auto-selección del historial
                    _performSearch(value);
                    focusNode.unfocus();
                  },
                  textInputAction: TextInputAction.search,
                );
              },
              optionsViewBuilder: (BuildContext context, AutocompleteOnSelected<Map<String, dynamic>> onSelected, Iterable<Map<String, dynamic>> options) {
                final optionsList = options.toList();
                final hasHistory = optionsList.any((o) => o['type'] == 'history');
                
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4.0,
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth,
                        maxHeight: 300,
                      ),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: optionsList.length + (hasHistory ? 1 : 0),
                        itemBuilder: (BuildContext context, int index) {
                          // Mostrar header para historial
                          if (hasHistory && index == 0) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.history,
                                    size: 16,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    languageProvider.translate('search_history'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          
                          final optionIndex = hasHistory ? index - 1 : index;
                          final option = optionsList[optionIndex];
                          final isHistory = option['type'] == 'history';
                          final value = option['value'] as String;
                          
                          return InkWell(
                            onTap: () => onSelected(option),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  Icon(
                                    isHistory ? Icons.history : Icons.label_outline,
                                    size: 18,
                                    color: isHistory 
                                        ? Theme.of(context).colorScheme.onSurfaceVariant
                                        : Theme.of(context).colorScheme.secondary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      value,
                                      style: TextStyle(
                                        color: Theme.of(context).textTheme.bodyLarge?.color,
                                        fontWeight: isHistory ? FontWeight.w400 : FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isHistory)
                                    Icon(
                                      Icons.north_west,
                                      size: 14,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            );
          }
        ),
        actions: [
          IconButton(
            icon: Icon(_hasSearchText ? Icons.close : Icons.search),
            onPressed: () {
              if (_hasSearchText) {
                // Limpiar el texto
                _searchController.clear();
                _lastInputText = '';
                setState(() {
                  _hasSearchText = false;
                });
              } else {
                // Ejecutar búsqueda
                _performSearch(_searchController.text);
              }
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu),
            onSelected: (value) {
              if (value == languageProvider.translate('my_account')) {
                if (_username != null) {
                  _showAccountMenu();
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SettingsView()),
                  ).then((_) {
                    _loadUser();
                    setState(() => _refreshId++);
                  });
                }
              } else if (value == languageProvider.translate('settings_title')) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsView()),
                ).then((_) {
                  _loadUser();
                  setState(() {
                    _refreshId++;
                  });
                });
              } else if (value == languageProvider.translate('go_to')) {
                // Show go to menu with options
                _showGoToMenu();
              } else if (value == languageProvider.translate('popular')) {
                _searchController.text = 'order:score';
                _performSearch('order:score');
              } else if (value == languageProvider.translate('browse')) {
                _showBrowseMenu();
              } else if (value == languageProvider.translate('about')) {
                _showAboutMenu();
              } else if (value == languageProvider.translate('downloads_queue')) {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const DownloadsQueueView()));
              } else if (value == languageProvider.translate('posts_followed_tags')) {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const FollowedTagsPostsView()));
              } else if (value == languageProvider.translate('donate')) {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const DonateView()));
              }
            },
            itemBuilder: (BuildContext context) {
              return {
                languageProvider.translate('my_account'),
                languageProvider.translate('go_to'),
                languageProvider.translate('popular'),
                languageProvider.translate('browse'),
                languageProvider.translate('about'),
                languageProvider.translate('downloads_queue'),
                languageProvider.translate('posts_followed_tags'),
                languageProvider.translate('donate'),
                languageProvider.translate('settings_title')
              }.map((String choice) {
                return PopupMenuItem<String>(
                  value: choice,
                  child: Text(choice),
                );
              }).toList();
            },
          ),
        ],
      ),
      body: GestureDetector(
        onTap: _dismissSuggestions,
        behavior: HitTestBehavior.translucent,
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            _handleScroll(notification);
            return false;
          },
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                // Física de página con mayor sensibilidad (menos recorrido para cambiar)
                physics: const _SensitivePageScrollPhysics(),
                // Permitir que se construyan páginas adyacentes para transición suave
                allowImplicitScrolling: true,
                // Usar PageScrollPhysics implícito para mejor snap
                padEnds: false,
                onPageChanged: (index) {
                  _dismissSuggestions();
                  setState(() => _currentPage = index + 1);
                },
                itemBuilder: (context, index) {
                  return PostGridPage(
                    key: ValueKey('grid-$_currentSearch-$index-$_refreshId'),
                    page: index + 1,
                    tags: _currentSearch,
                    filters: _filterService.getFilterString(),
                    sortOrder: _filterService.sortOrder,
                    isSelectionMode: _isSelectionMode,
                    selectedPostIds: _selectedPostIds,
                    onLongPress: _enterSelectionMode,
                    onToggleSelection: _togglePostSelection,
                    onPostsLoaded: (posts) {
                      for (final post in posts) {
                        _allLoadedPosts[post.id] = post;
                      }
                    },
                    onSearchRequest: (query, performSearch) {
                      setState(() {
                        _searchController.text = query;
                        _lastInputText = query;
                        if (performSearch) {
                          _performSearch(query);
                        }
                      });
                    },
                  );
                },
              ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "Page $_currentPage",
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                ),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            bottom: _isBottomBarVisible ? 0 : -120,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Container(
                height: 60,
                margin: const EdgeInsets.only(bottom: 8),
                color: Theme.of(context).colorScheme.surface.withOpacity(0.9),
                child: _isSelectionMode 
                  ? _buildSelectionBar()
                  : Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SavedSearchesView(
                            onSearchSelected: (query) {
                              _searchController.text = query;
                              _performSearch(query);
                            },
                          ),
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark, color: Theme.of(context).colorScheme.onSurface),
                        Text(languageProvider.translate('saved'), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: _showFilterMenu,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.filter_list, color: Theme.of(context).colorScheme.onSurface),
                        Text(languageProvider.translate('filters'), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      if (_username == null || _username!.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(languageProvider.translate('login_required')),
                            action: SnackBarAction(
                              label: languageProvider.translate('login'),
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const LoginView()),
                                );
                                await _loadUser();
                              },
                            ),
                          ),
                        );
                        return;
                      }
                      final favQuery = 'fav:$_username';
                      _searchController.text = favQuery;
                      _performSearch(favQuery);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.favorite, color: Theme.of(context).colorScheme.onSurface),
                        Text(languageProvider.translate('favorites'), style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              ),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// SENSITIVE PAGE SCROLL PHYSICS
// ===========================================================================
/// Física de página personalizada con mayor sensibilidad
/// Requiere menos recorrido del dedo para cambiar de página
class _SensitivePageScrollPhysics extends PageScrollPhysics {
  const _SensitivePageScrollPhysics({super.parent});

  @override
  _SensitivePageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _SensitivePageScrollPhysics(parent: buildParent(ancestor));
  }

  /// Reduce el umbral de velocidad mínima para el snap
  /// Valor más bajo = más sensible
  @override
  double get minFlingVelocity => 50.0; // Default es ~365

  /// Reduce la distancia mínima de arrastre para activar el cambio de página
  @override
  double get dragStartDistanceMotionThreshold => 3.0; // Default es ~3.5

  /// Aumenta la sensibilidad al momentum
  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position, 
    double velocity,
  ) {
    // Si hay algo de velocidad, amplificarla para que sea más fácil cambiar de página
    if (velocity.abs() > 20) {
      velocity = velocity * 1.5;
    }
    return super.createBallisticSimulation(position, velocity);
  }
}
