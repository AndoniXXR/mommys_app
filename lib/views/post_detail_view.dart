import 'dart:async';
import 'dart:ui';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/post.dart';
import '../models/comment.dart';
import '../services/api_service.dart';
import 'single_post_view.dart';
import 'edit_post_view.dart';
import 'notes_view.dart';
import 'add_to_set_view.dart';
import '../main.dart'; // Access languageProvider, postViewService

class PostDetailView extends StatefulWidget {
  final List<Post> initialPosts;
  final int initialIndex;
  final int initialPage;
  final String currentSearch;

  const PostDetailView({
    super.key,
    required this.initialPosts,
    required this.initialIndex,
    required this.initialPage,
    required this.currentSearch,
  });

  @override
  State<PostDetailView> createState() => _PostDetailViewState();
}

class _PostDetailViewState extends State<PostDetailView> {
  final ApiService _apiService = ApiService();
  late List<Post> _posts;
  late int _currentPage;
  late PageController _pageController;
  late String _activeSearch;
  bool _isLoading = false;
  bool _isBarVisible = true;
  bool _isMenuOpen = false;
  Timer? _slideshowTimer;
  bool _isSlideshowActive = false;
  double _dragOffset = 0;
  bool _isDragging = false;
  String? _username;

  @override
  void initState() {
    super.initState();
    _posts = widget.initialPosts;
    _currentPage = widget.initialPage;
    _activeSearch = widget.currentSearch;
    
    int initialPageIdx = widget.initialIndex;
    if (_currentPage > 1) {
      initialPageIdx += 1;
    }
    
    _pageController = PageController(initialPage: initialPageIdx);
    
    // Apply post view settings
    _applyViewSettings();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _username = prefs.getString('username');
    });
  }

  void _applyViewSettings() {
    // Keep screen on
    if (postViewService.keepScreenOn) {
      WakelockPlus.enable();
    }
    
    // Hide status bar
    if (postViewService.hideStatusBar) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.bottom]);
    }
    
    // Hide navigation bar
    if (postViewService.hideNavigationBar) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top]);
    }
    
    // Hide both
    if (postViewService.hideStatusBar && postViewService.hideNavigationBar) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _restoreViewSettings() {
    // Restore screen
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _slideshowTimer?.cancel();
    _pageController.dispose();
    _restoreViewSettings();
    super.dispose();
  }

  void _toggleSlideshow() {
    setState(() {
      _isSlideshowActive = !_isSlideshowActive;
      _isMenuOpen = false;
    });

    if (_isSlideshowActive) {
      _slideshowTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (mounted) {
          int currentIndex = _pageController.page?.round() ?? 0;
          if (currentIndex < _posts.length + (_currentPage > 1 ? 1 : 0)) {
            _pageController.nextPage(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          } else {
            _loadNextPage();
          }
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.translate('slideshow_started'))),
      );
    } else {
      _slideshowTimer?.cancel();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.translate('slideshow_stopped'))),
      );
    }
  }

  Future<void> _reloadCurrentPost({bool showMessage = true}) async {
    final post = _getCurrentPost();
    if (post == null) return;

    setState(() {
      _isMenuOpen = false;
      _isLoading = true;
    });

    try {
      final updatedPosts = await _apiService.fetchPosts(tags: 'id:${post.id}', limit: 1);
      if (updatedPosts.isNotEmpty) {
        setState(() {
          // Find index and replace
          int index = _posts.indexWhere((p) => p.id == post.id);
          if (index != -1) {
            _posts[index] = updatedPosts.first;
          }
          _isLoading = false;
        });
        if (mounted && showMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(languageProvider.translate('post_reloaded'))),
          );
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('error_reloading')}: $e')),
        );
      }
    }
  }

  void _updateSearch(String newSearch) {
    setState(() {
      _activeSearch = newSearch;
    });
  }

  void _showComments(int postId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<Comment>>(
                    future: _apiService.fetchComments(postId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }
                      final comments = snapshot.data ?? [];
                      if (comments.isEmpty) {
                        return Center(child: Text(languageProvider.translate('no_comments')));
                      }
                      return ListView.builder(
                        controller: scrollController,
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final comment = comments[index];
                          return ListTile(
                            title: Text(comment.creator, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(comment.body),
                            trailing: Text('Score: ${comment.score}'),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _downloadFile(String url, String ext, {Post? post}) async {
    try {
      bool hasPermission = false;
      
      if (Platform.isAndroid) {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        if (androidInfo.version.sdkInt >= 33) {
          // Check for notification permission on Android 13+
          var notificationStatus = await Permission.notification.status;
          if (!notificationStatus.isGranted) {
            notificationStatus = await Permission.notification.request();
          }
          hasPermission = notificationStatus.isGranted;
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

      if (hasPermission) {
        Directory? directory;
        String fileName;
        
        // Check if using custom location
        if (storageService.useCustomLocation && storageService.customDownloadPath.isNotEmpty) {
          directory = Directory(storageService.customDownloadPath);
          if (!await directory.exists()) {
            await directory.create(recursive: true);
          }
        } else {
          // Use default Android download manager location
          if (Platform.isAndroid) {
            directory = Directory('/storage/emulated/0/Download');
            if (!await directory.exists()) {
              directory = await getExternalStorageDirectory();
            }
          } else {
            directory = await getApplicationDocumentsDirectory();
          }
        }

        if (directory != null && post != null) {
          // Generate filename from template
          String generatedName = storageService.generateFilename(post.toJson());
          
          // Add prefix for hidden files if enabled
          final prefix = storageService.getFilenamePrefix();
          
          // Handle subfolders in the template
          if (generatedName.contains('/')) {
            final parts = generatedName.split('/');
            final subfolderPath = parts.sublist(0, parts.length - 1).join('/');
            generatedName = parts.last;
            
            // Create subfolders
            final fullPath = '${directory.path}/$subfolderPath';
            final subDir = Directory(fullPath);
            if (!await subDir.exists()) {
              await subDir.create(recursive: true);
            }
            directory = subDir;
          }
          
          fileName = '$prefix$generatedName.$ext';
          
          // Check for existing file if overwrite is disabled
          if (!storageService.overwriteDownloads) {
            final existingFile = File('${directory.path}/$fileName');
            if (await existingFile.exists()) {
              // Add timestamp to make unique
              final timestamp = DateTime.now().millisecondsSinceEpoch;
              fileName = '$prefix${generatedName}_$timestamp.$ext';
            }
          }
          
          await FlutterDownloader.enqueue(
            url: url,
            savedDir: directory.path,
            fileName: fileName,
            showNotification: !storageService.useCustomLocation, // Show notification only for default download manager
            openFileFromNotification: !storageService.useCustomLocation,
            saveInPublicStorage: !storageService.hideDownloadedPosts,
          );
          
          // Auto vote on download if enabled and logged in
          if (postViewService.voteOnDownload && _username != null && post != null) {
            await _apiService.votePost(post.id, 1);
          }
          
          // Auto favorite on download if enabled and logged in
          if (postViewService.favoriteOnDownload && _username != null && post != null) {
            await _apiService.favoritePost(post.id);
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(languageProvider.translate('download_started'))),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('permission_denied'))),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${languageProvider.translate('error_downloading')}: $e')),
      );
    }
  }

  Future<void> _loadPreviousPage() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final newPosts = await _apiService.fetchPosts(
        page: _currentPage - 1,
        tags: widget.currentSearch, // Keep using original search for pagination consistency
        limit: 25,
      );
      
      if (mounted) {
        setState(() {
          _posts = newPosts;
          _currentPage--;
          _isLoading = false;
          int jumpIndex = _currentPage > 1 ? 25 : 24;
          _pageController.jumpToPage(jumpIndex);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('error_loading_prev_page')}: $e')),
        );
      }
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final newPosts = await _apiService.fetchPosts(
        page: _currentPage + 1,
        tags: widget.currentSearch, // Keep using original search for pagination consistency
        limit: 25,
      );
      
      if (mounted) {
        setState(() {
          _posts = newPosts;
          _currentPage++;
          _isLoading = false;
          _pageController.jumpToPage(1);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('error_loading_next_page')}: $e')),
        );
      }
    }
  }

  Post? _getCurrentPost() {
    if (!_pageController.hasClients || _pageController.page == null) return null;
    
    int currentIndex = _pageController.page!.round();
    bool hasPrev = _currentPage > 1;
    
    int postIndex = hasPrev ? currentIndex - 1 : currentIndex;
    
    if (postIndex >= 0 && postIndex < _posts.length) {
      return _posts[postIndex];
    }
    return null;
  }

  void _showMenu() {
    setState(() {
      _isMenuOpen = !_isMenuOpen;
    });
  }

  /// Open edit post view
  Future<void> _openEditPost() async {
    final post = _getCurrentPost();
    if (post == null) return;

    final isLoggedIn = await _apiService.isLoggedIn();
    if (!isLoggedIn) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('login_required_edit'))),
        );
      }
      return;
    }

    if (mounted) {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => EditPostView(post: post),
        ),
      );
      
      // If the post was updated, reload it
      if (result == true) {
        _reloadCurrentPost();
      }
    }
  }

  /// Open notes view
  Future<void> _showNotesDialog() async {
    final post = _getCurrentPost();
    if (post == null) return;

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NotesView(post: post),
        ),
      );
    }
  }

  /// Open add to set view
  Future<void> _showAddToSetDialog() async {
    final post = _getCurrentPost();
    if (post == null) return;

    final isLoggedIn = await _apiService.isLoggedIn();
    if (!isLoggedIn) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('login_required_sets'))),
        );
      }
      return;
    }

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AddToSetView(post: post),
        ),
      );
    }
  }

  Widget _buildMenu() {
    if (!_isMenuOpen) return const SizedBox.shrink();

    final post = _getCurrentPost();
    if (post == null) return const SizedBox.shrink();

    return Positioned(
      bottom: 90,
      right: 20,
      child: Material(
        color: Colors.transparent,
        elevation: 8,
        child: Container(
          width: 250,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildMenuItem(
                    _isSlideshowActive ? Icons.stop_circle : Icons.slideshow,
                    _isSlideshowActive ? languageProvider.translate('stop_slideshow') : languageProvider.translate('start_slideshow'),
                    _toggleSlideshow,
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.edit, languageProvider.translate('edit_post'), () {
                    setState(() => _isMenuOpen = false);
                    _openEditPost();
                  }),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.collections_bookmark, languageProvider.translate('add_to_set'), () {
                    setState(() => _isMenuOpen = false);
                    _showAddToSetDialog();
                  }),
                  // Open in browser - hidden if disableShareOptions
                  if (!postViewService.disableShareOptions) ...[
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _buildMenuItem(Icons.open_in_browser, languageProvider.translate('open_in_browser'), () async {
                      setState(() => _isMenuOpen = false);
                      final url = Uri.parse('https://e621.net/posts/${post.id}');
                      try {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${languageProvider.translate('could_not_open')}: $e')),
                          );
                        }
                      }
                    }),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _buildMenuItem(Icons.share, languageProvider.translate('share_post'), () {
                      setState(() => _isMenuOpen = false);
                      Share.share('Check out this post on e621: https://e621.net/posts/${post.id}');
                    }),
                  ],
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.link, languageProvider.translate('copy_post_link'), () {
                    setState(() => _isMenuOpen = false);
                    Clipboard.setData(ClipboardData(text: 'https://e621.net/posts/${post.id}'));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(languageProvider.translate('link_copied'))),
                    );
                  }),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.copy, languageProvider.translate('copy_post_tags'), () {
                    setState(() => _isMenuOpen = false);
                    final allTags = [
                      ...post.tags.general,
                      ...post.tags.species,
                      ...post.tags.character,
                      ...post.tags.copyright,
                      ...post.tags.artist,
                      ...post.tags.invalid,
                      ...post.tags.lore,
                      ...post.tags.meta,
                    ].join(' ');
                    Clipboard.setData(ClipboardData(text: allTags));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(languageProvider.translate('tags_copied'))),
                    );
                  }),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.refresh, languageProvider.translate('reload_post'), _reloadCurrentPost),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.note, languageProvider.translate('check_notes'), () {
                    setState(() => _isMenuOpen = false);
                    _showNotesDialog();
                  }),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  _buildMenuItem(Icons.data_object, languageProvider.translate('view_json_info'), () {
                    setState(() => _isMenuOpen = false);
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(languageProvider.translate('json_info')),
                        content: SingleChildScrollView(
                          child: SelectableText(
                            const JsonEncoder.withIndent('  ').convert(post.toJson()),
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(languageProvider.translate('close')),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).iconTheme.color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(bool pullToClose, bool edgeNavigation, bool hasPrev, int itemCount) {
    return GestureDetector(
      onVerticalDragStart: pullToClose
          ? (details) {
              _isDragging = true;
              _dragOffset = 0;
            }
          : null,
      onVerticalDragUpdate: pullToClose
          ? (details) {
              if (_isDragging) {
                setState(() {
                  _dragOffset += details.delta.dy;
                });
              }
            }
          : null,
      onVerticalDragEnd: pullToClose
          ? (details) {
              _isDragging = false;
              final screenHeight = MediaQuery.of(context).size.height;
              if (_dragOffset.abs() > screenHeight * 0.45) {
                Navigator.of(context).pop({
                  'action': 'update_input',
                  'value': _activeSearch
                });
              } else {
                setState(() {
                  _dragOffset = 0;
                });
              }
            }
          : null,
      onTapUp: edgeNavigation
          ? (details) {
              final screenWidth = MediaQuery.of(context).size.width;
              final tapX = details.globalPosition.dx;
              
              if (tapX < screenWidth * 0.1) {
                final currentIndex = _pageController.page?.round() ?? 0;
                if (currentIndex > 0) {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                }
                return;
              }
              
              if (tapX > screenWidth * 0.9) {
                final currentIndex = _pageController.page?.round() ?? 0;
                if (currentIndex < itemCount - 1) {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                }
                return;
              }
              
              if (_isMenuOpen) {
                setState(() => _isMenuOpen = false);
              } else {
                setState(() => _isBarVisible = !_isBarVisible);
              }
            }
          : null,
      onTap: !edgeNavigation
          ? () {
              if (_isMenuOpen) {
                setState(() => _isMenuOpen = false);
              } else {
                setState(() => _isBarVisible = !_isBarVisible);
              }
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        transform: pullToClose
            ? Matrix4.translationValues(0, _dragOffset, 0)
            : Matrix4.identity(),
        child: NotificationListener<UserScrollNotification>(
          onNotification: (notification) {
            if (notification.direction == ScrollDirection.reverse) {
              if (_isBarVisible) setState(() => _isBarVisible = false);
              if (_isMenuOpen) setState(() => _isMenuOpen = false);
            } else if (notification.direction == ScrollDirection.forward) {
              if (!_isBarVisible) setState(() => _isBarVisible = true);
            }
            return true;
          },
          child: PageView.builder(
            controller: _pageController,
            itemCount: itemCount,
            onPageChanged: (index) {
              if (hasPrev && index == 0) {
                _loadPreviousPage();
              } else if (index == itemCount - 1) {
                _loadNextPage();
              }
            },
            itemBuilder: (context, index) {
              if (hasPrev && index == 0) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (index == itemCount - 1) {
                return const Center(child: CircularProgressIndicator());
              }

              int postIndex = hasPrev ? index - 1 : index;
              
              if (postIndex >= 0 && postIndex < _posts.length) {
                return SinglePostView(
                  post: _posts[postIndex],
                  currentSearch: _activeSearch,
                  onSearchUpdated: _updateSearch,
                  onDirectSearch: (tag) {
                    Navigator.of(context).pop({
                      'action': 'search',
                      'value': tag
                    });
                  },
                );
              }
              
              return Center(child: Text(languageProvider.translate('error_loading_post')));
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int itemCount = _posts.length;
    bool hasPrev = _currentPage > 1;
    bool hasNext = true;

    if (hasPrev) itemCount++;
    if (hasNext) itemCount++;
    
    // Check if back button should be shown
    final showBackButton = postViewService.showBackButton;
    // Check if pull to close is enabled
    final pullToClose = postViewService.pullToClose;
    // Check if edge navigation is enabled
    final edgeNavigation = postViewService.edgeNavigation;

    return ListenableBuilder(
      listenable: languageProvider,
      builder: (context, child) {
        return WillPopScope(
          onWillPop: () async {
            Navigator.of(context).pop({
              'action': 'update_input',
              'value': _activeSearch
            });
            return false;
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            appBar: showBackButton ? AppBar(
              title: Text('Page $_currentPage'),
            ) : null,
            body: Stack(
              children: [
                // Main content with gesture detection
                _buildMainContent(pullToClose, edgeNavigation, hasPrev, itemCount),
                // Bottom action bar
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  bottom: _isBarVisible ? 20 : -100,
                  left: 20,
                  right: 20,
                  child: SafeArea(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          height: 60,
                          color: Theme.of(context).colorScheme.surface.withOpacity(0.8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // Upvote button - hide score if option enabled
                              if (!postViewService.hidePostScore)
                                IconButton(
                                  icon: Icon(Icons.arrow_upward, color: Theme.of(context).colorScheme.onSurface),
                                  onPressed: () async {
                                    if (_username == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(languageProvider.translate('login_required'))),
                                      );
                                      return;
                                    }
                                    final post = _getCurrentPost();
                                    if (post != null) {
                                      final success = await _apiService.votePost(post.id, 1);
                                      if (mounted) {
                                        if (success) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(languageProvider.translate('upvoted'))),
                                          );
                                          _reloadCurrentPost(showMessage: false);
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(languageProvider.translate('vote_failed'))),
                                          );
                                        }
                                      }
                                    }
                                  },
                                ),
                              // Downvote button - hide score if option enabled
                              if (!postViewService.hidePostScore)
                                IconButton(
                                  icon: Icon(Icons.arrow_downward, color: Theme.of(context).colorScheme.onSurface),
                                  onPressed: () async {
                                    if (_username == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(languageProvider.translate('login_required'))),
                                      );
                                      return;
                                    }
                                    final post = _getCurrentPost();
                                    if (post != null) {
                                      final success = await _apiService.votePost(post.id, -1);
                                      if (mounted) {
                                        if (success) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(languageProvider.translate('downvoted'))),
                                          );
                                          _reloadCurrentPost(showMessage: false);
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(languageProvider.translate('vote_failed'))),
                                          );
                                        }
                                      }
                                    }
                                  },
                                ),
                              // Favorite button with hold to unfavorite
                              GestureDetector(
                                onTap: () async {
                                  if (_username == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(languageProvider.translate('login_required'))),
                                    );
                                    return;
                                  }
                                  final post = _getCurrentPost();
                                  if (post == null) return;
                                  
                                  if (post.isFavorited) {
                                    // If holdToUnfavorite is enabled, don't allow tap to unfavorite
                                    if (postViewService.holdToUnfavorite) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(languageProvider.translate('hold_to_unfavorite_hint'))),
                                      );
                                      return;
                                    }
                                    final success = await _apiService.unfavoritePost(post.id);
                                    if (mounted) {
                                      if (success) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(languageProvider.translate('removed_from_favorites'))),
                                        );
                                        _reloadCurrentPost(showMessage: false);
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(languageProvider.translate('favorite_failed'))),
                                        );
                                      }
                                    }
                                  } else {
                                    final success = await _apiService.favoritePost(post.id);
                                    if (mounted) {
                                      if (success) {
                                        // Auto vote on favorite if enabled
                                        if (postViewService.voteOnFavorite) {
                                          await _apiService.votePost(post.id, 1);
                                        }
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(languageProvider.translate('added_to_favorites'))),
                                        );
                                        _reloadCurrentPost(showMessage: false);
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(languageProvider.translate('favorite_failed'))),
                                        );
                                      }
                                    }
                                  }
                                },
                                onLongPress: () async {
                                  if (_username == null) return;
                                  final post = _getCurrentPost();
                                  if (post == null) return;
                                  
                                  if (post.isFavorited) {
                                    final success = await _apiService.unfavoritePost(post.id);
                                    if (mounted && success) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(languageProvider.translate('removed_from_favorites'))),
                                      );
                                      _reloadCurrentPost(showMessage: false);
                                    }
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Icon(
                                    _getCurrentPost()?.isFavorited == true ? Icons.favorite : Icons.favorite_border,
                                    color: _getCurrentPost()?.isFavorited == true ? Colors.red : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              // Comments button - hidden if option enabled
                              if (!postViewService.hideCommentsButton)
                                IconButton(
                                  icon: Icon(Icons.comment, color: Theme.of(context).colorScheme.onSurface),
                                  onPressed: () {
                                    int currentIndex = _pageController.page?.round() ?? 0;
                                    if (hasPrev) currentIndex--;
                                    if (currentIndex >= 0 && currentIndex < _posts.length) {
                                      _showComments(_posts[currentIndex].id);
                                    }
                                  },
                                ),
                              // Download button
                              IconButton(
                                icon: Icon(Icons.download, color: Theme.of(context).colorScheme.onSurface),
                                onPressed: () {
                                  int currentIndex = _pageController.page?.round() ?? 0;
                                  if (hasPrev) currentIndex--;
                                  if (currentIndex >= 0 && currentIndex < _posts.length) {
                                    final post = _posts[currentIndex];
                                    final url = post.file.url;
                                    if (url != null) {
                                      _downloadFile(url, post.file.ext, post: post);
                                    }
                                  }
                                },
                              ),
                              // Menu button - only show in fullscreen if option enabled
                              if (_isBarVisible || postViewService.fullscreenMenuButton)
                                IconButton(
                                  icon: const Icon(Icons.menu, color: Colors.white),
                                  onPressed: _showMenu,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _buildMenu(),
              ],
            ),
          ),
        );
      },
    );
  }
}
