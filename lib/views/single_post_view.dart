/// ===========================================================================
/// SINGLE POST VIEW - Individual Post Display Screen
/// ===========================================================================
/// 
/// This view displays a single post with all its details including:
/// 
/// - Media display (image/video/animation with fullscreen support)
/// - Video player with controls (supports WebM/VP9 via fvp)
/// - Tag display organized by category with tap actions
/// - Post information (score, favorites, rating, sources)
/// - Relationships section (parent posts, children, pools)
/// - Action buttons (favorite, vote, download, share)
/// - Comment section navigation
/// 
/// The view handles different media types:
/// - Images: Displayed with zoom/pan and fullscreen
/// - Videos (MP4/WebM): Played with Chewie controller
/// - Animations (GIF): Displayed as images
/// 
/// Tag interactions include: search, add to search, save, blacklist, wiki
/// ===========================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/post.dart';
import 'wiki_view.dart';
import 'pool_view.dart';
import 'post_detail_view.dart';
import 'fullscreen_media_view.dart';
import '../main.dart'; // Access languageProvider, settingsProvider, postViewService, adsService
import '../services/tag_follow_service.dart';
import '../services/search_tags_service.dart';
import '../services/api_service.dart';

/// Widget for displaying a single post with all its details and interactions
class SinglePostView extends StatefulWidget {
  /// The post data to display
  final Post post;
  
  /// Current search query (used for tag menu options)
  final String currentSearch;
  
  /// Callback when user wants to update the search query
  final Function(String)? onSearchUpdated;
  
  /// Callback when user wants to start a new direct search
  final Function(String)? onDirectSearch;
  
  /// Callback when user wants to navigate to a related post
  final Function(int)? onNavigateToPost;

  const SinglePostView({
    super.key,
    required this.post,
    required this.currentSearch,
    this.onSearchUpdated,
    this.onDirectSearch,
    this.onNavigateToPost,
  });

  @override
  State<SinglePostView> createState() => _SinglePostViewState();
}

class _SinglePostViewState extends State<SinglePostView> {
  // ===========================================================================
  // VIDEO PLAYER STATE
  // ===========================================================================
  
  /// Controller for the underlying video player
  VideoPlayerController? _videoPlayerController;
  
  /// Controller for the Chewie video player UI
  ChewieController? _chewieController;
  
  /// Whether the video has been successfully initialized
  bool _isVideoInitialized = false;
  
  /// Whether there was an error loading the video
  bool _videoError = false;
  
  /// Error message if video failed to load
  String? _videoErrorMessage;
  
  /// Currently displayed image URL (for quality switching)
  String? _currentImageUrl;

  // ===========================================================================
  // NAVIGATION STATE (prevents multiple taps)
  // ===========================================================================
  
  /// Flag to prevent multiple navigation calls while loading
  bool _isNavigating = false;
  
  /// Post ID currently being loaded (for showing loading indicator)
  int? _loadingPostId;

  @override
  void initState() {
    super.initState();
    // Initialize video player if post is a video type
    if (['webm', 'mp4'].contains(widget.post.file.ext)) {
      _initializeVideoPlayer();
    }
  }

  /// Initialize the video player with the appropriate URL and settings
  /// 
  /// Uses fvp backend (registered in main.dart) for WebM/VP9 support
  Future<void> _initializeVideoPlayer() async {
    String? url = _selectVideoUrl();
    
    if (url == null) {
      if (mounted) {
        setState(() {
          _videoError = true;
          _videoErrorMessage = 'Video URL not available';
        });
      }
      return;
    }
    
    try {
      // fvp is registered in main.dart, so video_player now uses FFmpeg backend
      // which supports WebM/VP9 natively
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(url),
        httpHeaders: {'User-Agent': 'App621/0.0.1 (by Loona on e621)'},
      );
      
      // Add error listener for video playback issues
      _videoPlayerController!.addListener(() {
        if (_videoPlayerController!.value.hasError && !_videoError) {
          if (mounted) {
            setState(() {
              _videoError = true;
              _videoErrorMessage = _videoPlayerController!.value.errorDescription;
            });
          }
        }
      });
      
      await _videoPlayerController!.initialize();
      
      // Set volume based on user preference (mute setting)
      final shouldMute = postViewService.muteVideos;
      await _videoPlayerController!.setVolume(shouldMute ? 0.0 : 1.0);
      
      // Configure Chewie controller with playback options
      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController!,
        autoPlay: true,           // Auto-start playback
        looping: true,            // Loop video continuously
        allowMuting: true,        // Show mute button
        allowFullScreen: true,    // Allow fullscreen mode
        allowPlaybackSpeedChanging: true,
        playbackSpeeds: const [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0],
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 8),
                Text(
                  languageProvider.translate('video_playback_error'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _openInBrowser(widget.post.file.url ?? ''),
                  icon: const Icon(Icons.open_in_browser),
                  label: Text(languageProvider.translate('open_in_browser')),
                ),
              ],
            ),
          );
        },
      );
      
      _isVideoInitialized = true;
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() {
          _videoError = true;
          _videoErrorMessage = e.toString();
        });
      }
    }
  }
  
  Future<void> _openInBrowser(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      // Ignore errors
    }
  }
  
  /// Select video URL - fvp supports WebM/VP9 via FFmpeg
  String? _selectVideoUrl() {
    return widget.post.file.url;
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageProvider,
      builder: (context, child) {
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner above posts
              if (adsService.bannerAdsAbovePosts)
                Container(
                  width: double.infinity,
                  height: 60,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(
                    child: Text(
                      '[Banner Ad Placeholder]',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              _buildMediaView(),
              _buildRelationshipsSection(),
              _buildInfoView(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMediaView() {
    String? url = widget.post.file.url;
    
    // Apply data saver mode - always use lowest quality
    final isDataSaver = postViewService.dataSaverMode;
    final loadHighRes = postViewService.loadHighResImages;
    
    // Select image quality
    if (!['webm', 'mp4'].contains(widget.post.file.ext)) {
      if (isDataSaver) {
        // Data saver: use preview (lowest) if available
        if (widget.post.preview.url != null) {
          url = widget.post.preview.url;
        } else if (widget.post.sample.has && widget.post.sample.url != null) {
          url = widget.post.sample.url;
        }
      } else if (loadHighRes) {
        // Load high resolution - use original file
        url = widget.post.file.url;
      } else if (settingsProvider.postQuality == 'low') {
        // Try sample, fallback to file
        if (widget.post.sample.has && widget.post.sample.url != null) {
          url = widget.post.sample.url;
        }
      } else if (settingsProvider.postQuality == 'medium') {
        // Try sample, fallback to file
        if (widget.post.sample.has && widget.post.sample.url != null) {
          url = widget.post.sample.url;
        }
      }
      // High uses file.url (default)
    }

    if (['webm', 'mp4'].contains(widget.post.file.ext)) {
      // Handle video posts
      final videoUrl = _selectVideoUrl();
      
      // Show error if video failed to load
      if (_videoError) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 8),
              Text(
                languageProvider.translate('video_playback_error'),
                textAlign: TextAlign.center,
              ),
              if (_videoErrorMessage != null) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _videoErrorMessage!,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (videoUrl != null)
                TextButton.icon(
                  onPressed: () => _openInBrowser(videoUrl),
                  icon: const Icon(Icons.open_in_browser),
                  label: Text(languageProvider.translate('open_in_browser')),
                ),
            ],
          ),
        );
      }
      
      if (videoUrl == null) {
        return Center(child: Text(languageProvider.translate('failed_load_image')));
      }
      
      // Use Chewie video player (with fvp FFmpeg backend for WebM support)
      if (_chewieController != null && _isVideoInitialized) {
        return GestureDetector(
          onTap: _openFullscreen,
          child: AspectRatio(
            aspectRatio: widget.post.file.width / widget.post.file.height,
            child: Chewie(controller: _chewieController!),
          ),
        );
      }
      
      return const Center(child: CircularProgressIndicator());
    }
    
    // Handle image posts
    if (url == null) {
      return Center(child: Text(languageProvider.translate('failed_load_image')));
    } else {
      // Save URL for fullscreen view
      _currentImageUrl = url;
      
      return GestureDetector(
        onTap: _openFullscreen,
        child: InteractiveViewer(
          child: Image.network(
            url,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                      : null,
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 8),
                    Text(languageProvider.translate('failed_load_image')),
                  ],
                ),
              );
            },
          ),
        ),
      );
    }
  }
  
  void _openFullscreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullscreenMediaView(
          post: widget.post,
          imageUrl: _currentImageUrl,
        ),
      ),
    );
  }

  Widget _buildRelationshipsSection() {
    final hasParent = widget.post.relationships.parentId != null;
    final hasChildren = widget.post.relationships.hasChildren && 
                        widget.post.relationships.children.isNotEmpty;
    final hasPools = widget.post.pools.isNotEmpty;
    
    // Don't show section if no relationships exist
    if (!hasParent && !hasChildren && !hasPools) {
      return const SizedBox.shrink();
    }
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Parent (Left)
          if (hasParent)
            Expanded(
              child: _buildParentSection(),
            )
          else if (hasChildren || hasPools)
            const Expanded(child: SizedBox()),
          
          // Children (Center)
          if (hasChildren)
            Expanded(
              flex: 2,
              child: _buildChildrenSection(),
            )
          else if (hasParent || hasPools)
            const Expanded(flex: 2, child: SizedBox()),
          
          // Pools (Right)
          if (hasPools)
            Expanded(
              child: _buildPoolsSection(),
            )
          else if (hasParent || hasChildren)
            const Expanded(child: SizedBox()),
        ],
      ),
    );
  }

  /// Builds the parent post section with loading indicator
  Widget _buildParentSection() {
    final parentId = widget.post.relationships.parentId!;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isNavigating ? null : () => _navigateToPost(parentId),
        borderRadius: BorderRadius.circular(8),
        splashColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        highlightColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      size: 14,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    languageProvider.translate('parent'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      letterSpacing: 0.2,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _loadingPostId == parentId
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      )
                    : Text(
                        '#$parentId',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the children posts section with expandable list
  /// Builds the children posts section with loading indicators and expandable list
  Widget _buildChildrenSection() {
    final children = widget.post.relationships.children;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.arrow_downward_rounded,
                size: 14,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${languageProvider.translate('children')} (${children.length})',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.2,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: children.take(5).map((childId) {
            final isLoading = _loadingPostId == childId;
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isNavigating ? null : () => _navigateToPost(childId),
                borderRadius: BorderRadius.circular(8),
                splashColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
                highlightColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: isLoading
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onSecondaryContainer,
                          ),
                        )
                      : Text(
                          '#$childId',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).colorScheme.onSecondaryContainer,
                          ),
                        ),
                ),
              ),
            );
          }).toList(),
        ),
        // Interactive "+N more" button
        if (children.length > 5)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isNavigating ? null : () => _showAllChildrenDialog(children),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    '+${children.length - 5} ${languageProvider.translate('more')}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
  
  /// Shows a dialog with all children posts
  void _showAllChildrenDialog(List<int> children) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.arrow_downward_rounded, color: Theme.of(context).colorScheme.secondary),
            const SizedBox(width: 8),
            Text('${languageProvider.translate('children')} (${children.length})'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: children.map((childId) {
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _navigateToPost(childId);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '#$childId',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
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
  }

  /// Builds the pools section with expandable list
  Widget _buildPoolsSection() {
    final pools = widget.post.pools;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.collections_bookmark_rounded,
                size: 14,
                color: Theme.of(context).colorScheme.tertiary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${languageProvider.translate('pools')} (${pools.length})',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.2,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.end,
          children: pools.take(3).map((poolId) {
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isNavigating ? null : () => _navigateToPool(poolId),
                borderRadius: BorderRadius.circular(8),
                splashColor: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.3),
                highlightColor: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$poolId',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        // Interactive "+N more" button for pools
        if (pools.length > 3)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isNavigating ? null : () => _showAllPoolsDialog(pools),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    '+${pools.length - 3} ${languageProvider.translate('more')}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
  
  /// Shows a dialog with all pools
  void _showAllPoolsDialog(List<int> pools) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.collections_bookmark_rounded, color: Theme.of(context).colorScheme.tertiary),
            const SizedBox(width: 8),
            Text('${languageProvider.translate('pools')} (${pools.length})'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: pools.map((poolId) {
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _navigateToPool(poolId);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '#$poolId',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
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
  }

  /// Navigates to a specific post by ID with loading indicator and debounce
  void _navigateToPost(int postId) async {
    // Prevent multiple taps
    if (_isNavigating) return;
    
    // If callback provided, use it (for navigation within same view)
    if (widget.onNavigateToPost != null) {
      widget.onNavigateToPost!(postId);
      return;
    }
    
    // Set loading state
    setState(() {
      _isNavigating = true;
      _loadingPostId = postId;
    });
    
    try {
      // Fetch the post from API
      final apiService = ApiService();
      final post = await apiService.fetchPost(postId);
      
      if (post != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PostDetailView(
              initialPosts: [post],
              initialIndex: 0,
              initialPage: 1,
              currentSearch: 'id:$postId',
            ),
          ),
        );
      }
    } finally {
      // Reset loading state
      if (mounted) {
        setState(() {
          _isNavigating = false;
          _loadingPostId = null;
        });
      }
    }
  }

  /// Navigates to a pool view with debounce protection
  void _navigateToPool(int poolId) {
    // Prevent multiple taps
    if (_isNavigating) return;
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PoolView(poolId: poolId),
      ),
    );
  }

  Widget _buildInfoView() {
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Description
          if (widget.post.description != null && widget.post.description!.isNotEmpty)
            MarkdownBody(
              data: widget.post.description!,
              onTapLink: (text, href, title) {
                if (href != null) {
                  launchUrl(Uri.parse(href));
                }
              },
            ),
          if (widget.post.description != null && widget.post.description!.isNotEmpty)
            const SizedBox(height: 10),

          // Two columns: Tags and Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tags Column
              Expanded(
                flex: 1,
                child: _buildTagsSection(),
              ),
              const SizedBox(width: 10),
              // Details Column
              Expanded(
                flex: 1,
                child: _buildPostDetailsSection(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPostDetailsSection() {
    // Check if score should be hidden
    final hideScore = postViewService.hidePostScore;
    // Check if description should always be expanded
    final alwaysExpand = postViewService.alwaysExpandDescription;
    
    return ExpansionTile(
      title: Text(languageProvider.translate('post_details'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      initiallyExpanded: alwaysExpand,
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Text("ID: ${widget.post.id}"),
               Text("${languageProvider.translate('dimensions')}: ${widget.post.file.width}x${widget.post.file.height}"),
               Text("${languageProvider.translate('type')}: ${widget.post.file.ext.toUpperCase()}"),
               Text("${languageProvider.translate('rating')}: ${widget.post.rating.toUpperCase()}"),
               // Only show score if not hidden
               if (!hideScore)
                 Text("${languageProvider.translate('score')}: ${widget.post.score.total} (⬆️${widget.post.score.up} ⬇️${widget.post.score.down})"),
               Text("${languageProvider.translate('favs')}: ${widget.post.favCount} ❤️"),
               
               if (widget.post.sources.isNotEmpty) ...[
                 const SizedBox(height: 10),
                 Text("${languageProvider.translate('sources')}:", style: const TextStyle(fontWeight: FontWeight.bold)),
                 ...widget.post.sources.map((s) => GestureDetector(
                   onTap: () => launchUrl(Uri.parse(s)),
                   child: Padding(
                     padding: const EdgeInsets.symmetric(vertical: 2.0),
                     child: Text(
                       s, 
                       style: const TextStyle(color: Colors.blue, decoration: TextDecoration.underline, fontSize: 12),
                       overflow: TextOverflow.ellipsis,
                     ),
                   ),
                 ))
               ]
            ],
          ),
        )
      ]
    );
  }

  Widget _buildTagsSection() {
    int totalTags = widget.post.tags.artist.length +
        widget.post.tags.character.length +
        widget.post.tags.copyright.length +
        widget.post.tags.species.length +
        widget.post.tags.general.length +
        widget.post.tags.meta.length +
        widget.post.tags.lore.length +
        widget.post.tags.invalid.length;

    // Check if tags should always be expanded
    final alwaysExpand = postViewService.alwaysExpandTags;

    return ExpansionTile(
      title: Text('${languageProvider.translate('tags')} ($totalTags)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      initiallyExpanded: alwaysExpand,
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTagCategory(languageProvider.translate('artist'), widget.post.tags.artist, Colors.orange),
              _buildTagCategory(languageProvider.translate('character'), widget.post.tags.character, Colors.green),
              _buildTagCategory(languageProvider.translate('copyright'), widget.post.tags.copyright, Colors.purpleAccent),
              _buildTagCategory(languageProvider.translate('species'), widget.post.tags.species, Colors.red),
              _buildTagCategory(languageProvider.translate('general'), widget.post.tags.general, Colors.blue),
              _buildTagCategory(languageProvider.translate('meta'), widget.post.tags.meta, Colors.white),
              _buildTagCategory(languageProvider.translate('lore'), widget.post.tags.lore, Colors.white),
              _buildTagCategory(languageProvider.translate('invalid'), widget.post.tags.invalid, Colors.red),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTagCategory(String title, List<String> tags, Color color) {
    if (tags.isEmpty) return const SizedBox.shrink();
    
    // Adjust color for light mode if it's white
    Color displayColor = color;
    if (color == Colors.white && Theme.of(context).brightness == Brightness.light) {
      displayColor = Colors.black;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
          const SizedBox(height: 4),
          ...tags.map((tag) => GestureDetector(
            behavior: HitTestBehavior.opaque, // Hace que toda el área sea táctil
            onTapDown: (details) => _showTagMenu(context, details.globalPosition, tag),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
              child: Text(tag, style: TextStyle(color: displayColor, fontSize: 13)),
            ),
          )),
        ],
      ),
    );
  }

  void _showTagMenu(BuildContext context, Offset position, String tag) async {
    print('DEBUG: _showTagMenu called');
    print('DEBUG: Current language: ${languageProvider.currentLanguage}');
    print('DEBUG: Translated search_tag: ${languageProvider.translate('search_tag')}');
    
    final value = await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        PopupMenuItem(
          value: 'search',
          child: Text('${languageProvider.translate('search_tag')} [${languageProvider.currentLanguage}] "$tag"'),
        ),
        PopupMenuItem(
          value: 'add_to_current',
          child: Text(languageProvider.translate('add_to_current_search')),
        ),
        PopupMenuItem(
          value: 'remove_from_current',
          child: Text(languageProvider.translate('remove_from_current_search')),
        ),
        PopupMenuItem(
          value: 'save_search',
          child: Text(languageProvider.translate('add_to_saved_searches')),
        ),
        PopupMenuItem(
          value: 'blacklist',
          child: Text(languageProvider.translate('add_to_blacklist')),
        ),
        PopupMenuItem(
          value: 'follow',
          child: Text(languageProvider.translate('follow_tag_action')),
        ),
        PopupMenuItem(
          value: 'unfollow',
          child: Text(languageProvider.translate('unfollow_tag_action')),
        ),
        PopupMenuItem(
          value: 'wiki',
          child: Text(languageProvider.translate('view_wiki')),
        ),
        PopupMenuItem(
          value: 'copy',
          child: Text(languageProvider.translate('copy_to_clipboard')),
        ),
      ],
    );

    if (value == null) return;

    // Check auth for restricted actions
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('username');
    final apiKey = prefs.getString('api_key');
    final isLoggedIn = username != null && username.isNotEmpty && apiKey != null && apiKey.isNotEmpty;

    if (!mounted) return;

    switch (value) {
      case 'search':
        if (widget.onDirectSearch != null) {
          widget.onDirectSearch!(tag);
        } else {
          Navigator.pop(context, {'action': 'search', 'value': tag});
        }
        break;
      case 'add_to_current':
        final newSearch = "${widget.currentSearch} $tag".trim();
        if (widget.onSearchUpdated != null) {
          widget.onSearchUpdated!(newSearch);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${languageProvider.translate('added_to_search')}: "$tag"')),
          );
        } else {
          Navigator.pop(context, {'action': 'update_input', 'value': newSearch});
        }
        break;
      case 'remove_from_current':
        final newSearch = widget.currentSearch.replaceAll(tag, "").replaceAll(RegExp(r'\s+'), ' ').trim();
        if (widget.onSearchUpdated != null) {
          widget.onSearchUpdated!(newSearch);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${languageProvider.translate('removed_from_search')}: "$tag"')),
          );
        } else {
          Navigator.pop(context, {'action': 'update_input', 'value': newSearch});
        }
        break;
      case 'save_search':
        // Add tag as a saved search
        await SearchTagsService().addSavedSearch(tag, tag);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${languageProvider.translate('added_to_saved_searches')}: "$tag"')),
          );
        }
        break;
      case 'blacklist':
        // Add tag to local blacklist
        final prefs = await SharedPreferences.getInstance();
        final currentBlacklist = prefs.getStringList('blacklist_tags') ?? [];
        if (!currentBlacklist.contains(tag)) {
          currentBlacklist.add(tag);
          await prefs.setStringList('blacklist_tags', currentBlacklist);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${languageProvider.translate('added_to_blacklist')}: "$tag"')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(languageProvider.translate('tag_already_blacklisted'))),
            );
          }
        }
        break;
      case 'follow':
        // Request notification permission first
        final notificationStatus = await Permission.notification.status;
        if (!notificationStatus.isGranted) {
          final result = await Permission.notification.request();
          if (!result.isGranted && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(languageProvider.translate('notification_permission_denied'))),
            );
            // Still follow the tag, but warn about notifications
          }
        }
        // Follow this tag for notifications
        await TagFollowService().addFollowedTag(tag);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${languageProvider.translate('now_following_tag')}: "$tag"')),
          );
        }
        break;
      case 'unfollow':
        // Unfollow this tag
        await TagFollowService().removeFollowedTag(tag);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${languageProvider.translate('unfollowed_tag')}: "$tag"')),
          );
        }
        break;
      case 'wiki':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WikiView(
              tagName: tag,
            ),
          ),
        );
        break;
      case 'copy':
        Clipboard.setData(ClipboardData(text: tag));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(languageProvider.translate('copied_to_clipboard'))));
        break;
    }
  }
}
