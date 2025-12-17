import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/post.dart';
import '../services/post_cache_service.dart';
import 'post_detail_view.dart';

import '../main.dart'; // Access settingsProvider, gridCustomizationService, adsService

class PostGridPage extends StatefulWidget {
  final int page;
  final String tags;
  final String filters;
  final int sortOrder;
  final Function(String query, bool performSearch)? onSearchRequest;
  final VoidCallback? onRefresh;
  
  // Selection mode
  final bool isSelectionMode;
  final Set<int> selectedPostIds;
  final Function(Post)? onLongPress;
  final Function(Post)? onToggleSelection;
  final Function(List<Post>)? onPostsLoaded;

  const PostGridPage({
    super.key,
    required this.page,
    required this.tags,
    this.filters = '',
    this.sortOrder = 0,
    this.onSearchRequest,
    this.onRefresh,
    this.isSelectionMode = false,
    this.selectedPostIds = const {},
    this.onLongPress,
    this.onToggleSelection,
    this.onPostsLoaded,
  });

  @override
  State<PostGridPage> createState() => _PostGridPageState();
}

class _PostGridPageState extends State<PostGridPage> with AutomaticKeepAliveClientMixin {
  final PostCacheService _cacheService = PostCacheService();
  late Future<List<Post>> _postsFuture;
  
  /// Flag to prevent multiple simultaneous loads
  bool _isLoading = false;
  
  /// Track settings that require post reload vs just UI refresh
  int _lastPostsPerPage = 0;
  bool _lastHideViewedPosts = false;

  @override
  void initState() {
    super.initState();
    _lastPostsPerPage = gridCustomizationService.postsPerPage;
    _lastHideViewedPosts = gridCustomizationService.hideViewedPosts;
    gridCustomizationService.addListener(_onGridSettingsChanged);
    _loadPosts();
  }

  @override
  void dispose() {
    gridCustomizationService.removeListener(_onGridSettingsChanged);
    super.dispose();
  }

  void _onGridSettingsChanged() {
    if (!mounted) return;
    
    // Check if we need to reload posts (only for settings that affect data)
    final needsReload = _lastPostsPerPage != gridCustomizationService.postsPerPage ||
                        _lastHideViewedPosts != gridCustomizationService.hideViewedPosts;
    
    if (needsReload) {
      _lastPostsPerPage = gridCustomizationService.postsPerPage;
      _lastHideViewedPosts = gridCustomizationService.hideViewedPosts;
      setState(() {
        _loadPosts();
      });
    } else {
      // Just refresh UI for visual-only changes (like grid size, aspect ratio, etc.)
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(PostGridPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tags != widget.tags || 
        oldWidget.page != widget.page || 
        oldWidget.filters != widget.filters ||
        oldWidget.sortOrder != widget.sortOrder) {
      _loadPosts();
    }
  }

  void _loadPosts() {
    if (_isLoading) return;
    _isLoading = true;
    
    final limit = gridCustomizationService.postsPerPage;
    
    // Use cache service with prefetching
    _postsFuture = _cacheService.getPosts(
      page: widget.page,
      tags: widget.tags,
      filters: widget.filters,
      sortOrder: widget.sortOrder,
      limit: limit,
      prefetch: true, // Enable prefetching of adjacent pages
    ).then((posts) {
      _isLoading = false;
      
      // Filter viewed posts if hideViewedPosts is enabled
      if (gridCustomizationService.hideViewedPosts) {
        posts = posts.where((post) => !gridCustomizationService.isPostViewed(post.id)).toList();
      }
      
      // Notify parent about loaded posts
      widget.onPostsLoaded?.call(posts);
      
      return posts;
    }).catchError((e) {
      _isLoading = false;
      throw e;
    });
  }

  Future<void> _handleRefresh() async {
    // Invalidate cache for this search to force fresh data
    _cacheService.invalidateSearch(
      tags: widget.tags,
      filters: widget.filters,
      sortOrder: widget.sortOrder,
    );
    setState(() {
      _loadPosts();
    });
    widget.onRefresh?.call();
  }

  @override
  bool get wantKeepAlive => true;

  Widget _buildPostItem(Post post, int index, List<Post> posts) {
    final isViewed = gridCustomizationService.isPostViewed(post.id);
    final isSelected = widget.selectedPostIds.contains(post.id);
    
    return GestureDetector(
      onTap: () async {
        // If in selection mode, toggle selection instead of opening post
        if (widget.isSelectionMode) {
          widget.onToggleSelection?.call(post);
          return;
        }
        
        // Mark as viewed
        gridCustomizationService.markPostAsViewed(post.id);
        
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PostDetailView(
              initialPosts: posts,
              initialIndex: index,
              initialPage: widget.page,
              currentSearch: widget.tags,
            ),
          ),
        );
        
        // Check if interstitial ad should be shown
        if (mounted) {
          final shouldShowAd = await adsService.onPostViewComplete();
          if (shouldShowAd && mounted) {
            await adsService.showInterstitialAd(context);
          }
        }

        if (result != null && result is Map && widget.onSearchRequest != null) {
          final action = result['action'];
          final value = result['value'];
          if (action == 'search') {
            widget.onSearchRequest!(value, true);
          } else if (action == 'update_input') {
            widget.onSearchRequest!(value, false);
          }
        }
      },
      onLongPress: () {
        widget.onLongPress?.call(post);
      },
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Builder(
              builder: (context) {
                String? url = post.preview.url;
                if (settingsProvider.thumbnailQuality == 'medium' && post.sample.has && post.sample.url != null) {
                  url = post.sample.url;
                }
                
                // Handle GIF playback
                if (gridCustomizationService.playGifs && post.file.ext == 'gif' && post.file.url != null) {
                  url = post.file.url;
                }
                
                if (url == null) {
                   return Container(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.9),
                    child: Center(child: Text("Deleted", style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
                  );
                }

                // Use CachedNetworkImage for better performance and disk caching
                return CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  fadeInDuration: const Duration(milliseconds: 150),
                  fadeOutDuration: const Duration(milliseconds: 150),
                  memCacheWidth: 300, // Limit memory cache size for thumbnails
                  placeholder: (context, url) => Container(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                  ),
                  errorWidget: (context, url, error) => const Center(child: Icon(Icons.error)),
                );
              }
            ),
            // Darken viewed posts overlay
            if (gridCustomizationService.darkenViewedPosts && isViewed)
              Container(
                color: Colors.black.withOpacity(0.5),
              ),
          // Statistics bar at bottom
          if (gridCustomizationService.showStatistics)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                color: Theme.of(context).colorScheme.surface.withOpacity(0.7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "⬆️${post.score.total}",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      "❤️${post.favCount}",
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Video indicator
          if (['webm', 'mp4'].contains(post.file.ext))
            const Positioned(
              top: 5,
              right: 5,
              child: Icon(Icons.play_circle_fill, color: Colors.white70, size: 20),
            ),
          // GIF indicator
          if (post.file.ext == 'gif')
            Positioned(
              top: 5,
              right: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'GIF',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          // New post icon
          if (gridCustomizationService.showNewPostIcon && _isNewPost(post))
            Positioned(
              top: 5,
              left: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'NEW',
                  style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          // Info button
          if (gridCustomizationService.showInfoButton)
            Positioned(
              bottom: gridCustomizationService.showStatistics ? 24 : 5,
              right: 5,
              child: GestureDetector(
                onTap: () => _showPostInfo(post),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.info_outline, color: Colors.white, size: 16),
                ),
              ),
            ),
          // Status color indicator
          if (gridCustomizationService.showStatusColors)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 3,
                color: _getStatusColor(post),
              ),
            ),
          // Selection mode overlay and checkbox
          if (widget.isSelectionMode) ...[
            // Selection overlay
            if (isSelected)
              Container(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
              ),
            // Selection checkbox - simple check icon
            Positioned(
              top: 8,
              left: 8,
              child: Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected 
                    ? Theme.of(context).colorScheme.primary 
                    : Colors.white,
                size: 28,
                shadows: const [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
    );
  }

  bool _isNewPost(Post post) {
    // Consider a post "new" if it's among the highest IDs (recent posts have higher IDs)
    // Since we don't have createdAt, we use ID as a proxy for newness
    // A post is "new" if not yet viewed and has a high ID
    return !gridCustomizationService.isPostViewed(post.id);
  }

  Color _getStatusColor(Post post) {
    switch (post.rating) {
      case 'e':
        return Colors.red;
      case 'q':
        return Colors.yellow;
      case 's':
        return Colors.green;
      default:
        return Colors.transparent;
    }
  }

  void _showPostInfo(Post post) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Post #${post.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rating: ${post.rating.toUpperCase()}'),
            Text('Score: ${post.score.total}'),
            Text('Favorites: ${post.favCount}'),
            Text('Size: ${post.file.width}x${post.file.height}'),
            Text('Type: ${post.file.ext.toUpperCase()}'),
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<Post>>(
      future: _postsFuture,
      builder: (context, snapshot) {
        // Mostrar indicador de carga sutil que no bloquea la UI
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(strokeWidth: 2),
                  SizedBox(height: 16),
                  Text('Loading...', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          );
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No posts found'));
        }

        final posts = snapshot.data!;
        final crossAxisCount = gridCustomizationService.postsPerRow;
        final aspectRatio = gridCustomizationService.getAspectRatio();
        
        Widget gridView = GridView.builder(
          padding: EdgeInsets.zero,
          // Pre-build items off-screen for smoother scrolling
          cacheExtent: 500,
          // Física más responsiva para scroll vertical
          physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
          // Use addAutomaticKeepAlives for better performance
          addAutomaticKeepAlives: true,
          addRepaintBoundaries: true,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: aspectRatio,
            crossAxisSpacing: 1,
            mainAxisSpacing: 1,
          ),
          itemCount: posts.length,
          itemBuilder: (context, index) {
            return _buildPostItem(posts[index], index, posts);
          },
        );

        // Wrap with RefreshIndicator if pull to refresh is enabled
        if (gridCustomizationService.enablePullToRefresh) {
          gridView = RefreshIndicator(
            onRefresh: _handleRefresh,
            child: gridView,
          );
        }

        // Add navigation buttons if enabled
        if (gridCustomizationService.showNextPrevButtons) {
          return Column(
            children: [
              Expanded(child: gridView),
              // Banner ad in grid if enabled
              if (adsService.bannerAdsInGrid)
                adsService.buildBannerAd(height: 50),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Theme.of(context).colorScheme.surface,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton.icon(
                      onPressed: widget.page > 1 ? () {
                        // Navigate to previous page - handled by parent
                      } : null,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Prev'),
                    ),
                    Text('Page ${widget.page}'),
                    ElevatedButton.icon(
                      onPressed: posts.isNotEmpty ? () {
                        // Navigate to next page - handled by parent
                      } : null,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Next'),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        // If no navigation buttons but banner ads enabled, wrap in column
        if (adsService.bannerAdsInGrid) {
          return Column(
            children: [
              Expanded(child: gridView),
              adsService.buildBannerAd(height: 50),
            ],
          );
        }

        return gridView;
      },
    );
  }
}
