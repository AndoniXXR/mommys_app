import 'package:flutter/material.dart';
import '../../main.dart';
import '../../services/tag_follow_service.dart';
import '../../services/api_service.dart';
import '../../models/post.dart';
import '../post_detail_view.dart';

class FollowedTagsPostsView extends StatefulWidget {
  const FollowedTagsPostsView({super.key});

  @override
  State<FollowedTagsPostsView> createState() => _FollowedTagsPostsViewState();
}

class _FollowedTagsPostsViewState extends State<FollowedTagsPostsView> {
  final TagFollowService _tagFollowService = TagFollowService();
  final ApiService _apiService = ApiService();
  List<Post> _posts = [];
  bool _isLoading = true;
  String? _error;
  int _currentPage = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMorePosts();
      }
    }
  }

  String _buildSearchQuery() {
    final followedTags = _tagFollowService.followedTags;
    if (followedTags.isEmpty) return '';
    
    // Combinar tags con OR usando ~
    // Formato: ~tag1 ~tag2 ~tag3 para buscar posts que contengan cualquiera de esos tags
    return followedTags.map((t) => '~${t.tag}').join(' ');
  }

  Future<void> _loadPosts() async {
    final query = _buildSearchQuery();
    if (query.isEmpty) {
      setState(() {
        _isLoading = false;
        _posts = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _currentPage = 1;
    });

    try {
      final posts = await _apiService.fetchPosts(
        page: _currentPage,
        tags: query,
      );
      setState(() {
        _posts = posts;
        _hasMore = posts.length >= 75;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoading) return;
    
    final query = _buildSearchQuery();
    if (query.isEmpty) return;

    setState(() => _isLoading = true);
    _currentPage++;

    try {
      final posts = await _apiService.fetchPosts(
        page: _currentPage,
        tags: query,
      );
      setState(() {
        _posts.addAll(posts);
        _hasMore = posts.length >= 75;
        _isLoading = false;
      });
    } catch (e) {
      _currentPage--;
      setState(() => _isLoading = false);
    }
  }

  void _openPost(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailView(
          initialPosts: _posts,
          initialIndex: index,
          initialPage: _currentPage,
          currentSearch: _buildSearchQuery(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final followedTags = _tagFollowService.followedTags;

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('posts_followed_tags')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPosts,
          ),
        ],
      ),
      body: Column(
        children: [
          // Info bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                Icon(Icons.label, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${followedTags.length} ${languageProvider.translate('followed_tags_count')}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  '${_posts.length} ${languageProvider.translate('posts_count')}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          // Tags chips
          if (followedTags.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: followedTags.map((tag) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Chip(
                      label: Text(tag.tag),
                      avatar: const Icon(Icons.label, size: 16),
                    ),
                  );
                }).toList(),
              ),
            ),
          const Divider(height: 1),
          // Content
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final followedTags = _tagFollowService.followedTags;

    if (followedTags.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.label_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('no_followed_tags'),
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              languageProvider.translate('follow_tags_hint'),
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (_isLoading && _posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadPosts,
              child: Text(languageProvider.translate('retry')),
            ),
          ],
        ),
      );
    }

    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.image_not_supported, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('no_posts_found'),
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: GridView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(4),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: _posts.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _posts.length) {
            return const Center(child: CircularProgressIndicator());
          }

          final post = _posts[index];
          final previewUrl = post.preview.url ?? '';
          final fileExt = post.file.ext;
          return GestureDetector(
            onTap: () => _openPost(index),
            child: Stack(
              fit: StackFit.expand,
              children: [
                previewUrl.isNotEmpty
                    ? Image.network(
                        previewUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: Colors.grey[300],
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.error),
                        ),
                      )
                    : Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.image_not_supported),
                      ),
                // Type indicator
                if (fileExt == 'webm' || fileExt == 'mp4')
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Icon(Icons.play_arrow, color: Colors.white, size: 16),
                    ),
                  ),
                if (fileExt == 'gif')
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('GIF', style: TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
