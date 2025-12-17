import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../main.dart';
import 'post_detail_view.dart';

class PoolView extends StatefulWidget {
  final int poolId;
  final String? poolName;

  const PoolView({
    super.key,
    required this.poolId,
    this.poolName,
  });

  @override
  State<PoolView> createState() => _PoolViewState();
}

class _PoolViewState extends State<PoolView> {
  final ApiService _apiService = ApiService();
  List<Post> _posts = [];
  Map<String, dynamic>? _poolInfo;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadPoolData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      _loadMorePosts();
    }
  }

  Future<void> _loadPoolData() async {
    setState(() => _isLoading = true);
    
    try {
      // Load pool info and first page of posts in parallel
      final results = await Future.wait([
        _apiService.fetchPool(widget.poolId),
        _apiService.fetchPoolPosts(widget.poolId, page: 1),
      ]);
      
      if (mounted) {
        setState(() {
          _poolInfo = results[0] as Map<String, dynamic>?;
          _posts = results[1] as List<Post>;
          _isLoading = false;
          _hasMore = _posts.length >= 75;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('error')}: $e')),
        );
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoadingMore || !_hasMore) return;
    
    setState(() => _isLoadingMore = true);
    
    try {
      final newPosts = await _apiService.fetchPoolPosts(
        widget.poolId, 
        page: _currentPage + 1,
      );
      
      if (mounted) {
        setState(() {
          _currentPage++;
          _posts.addAll(newPosts);
          _hasMore = newPosts.length >= 75;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  void _openPost(Post post, int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailView(
          initialPosts: _posts,
          initialIndex: index,
          initialPage: 1,
          currentSearch: 'pool:${widget.poolId}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final poolName = _poolInfo?['name'] ?? widget.poolName ?? 'Pool #${widget.poolId}';
    final poolDescription = _poolInfo?['description'] as String?;
    final postCount = _poolInfo?['post_count'] as int? ?? _posts.length;
    final category = _poolInfo?['category'] as String? ?? '';
    
    return Scaffold(
      appBar: AppBar(
        title: Text(poolName.toString().replaceAll('_', ' ')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Pool info header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            category == 'series' 
                                ? Icons.collections_bookmark 
                                : Icons.photo_library,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            category == 'series' 
                                ? languageProvider.translate('series')
                                : languageProvider.translate('collection'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$postCount ${languageProvider.translate('posts')}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (poolDescription != null && poolDescription.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          poolDescription,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                
                // Posts grid
                Expanded(
                  child: _posts.isEmpty
                      ? Center(
                          child: Text(languageProvider.translate('no_posts')),
                        )
                      : GridView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(4),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                          ),
                          itemCount: _posts.length + (_isLoadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= _posts.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            
                            final post = _posts[index];
                            return _buildPostTile(post, index);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildPostTile(Post post, int index) {
    final isVideo = ['webm', 'mp4'].contains(post.file.ext);
    final isGif = post.file.ext == 'gif';
    
    return GestureDetector(
      onTap: () => _openPost(post, index),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Thumbnail
          post.preview.url != null
              ? Image.network(
                  post.preview.url!,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.error_outline),
                    );
                  },
                )
              : Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.image_not_supported),
                ),
          
          // Video/GIF indicator
          if (isVideo || isGif)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  isVideo ? Icons.videocam : Icons.gif,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          
          // Post number in pool
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '#${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
