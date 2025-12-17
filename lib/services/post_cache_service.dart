// ===========================================================================
// POST CACHE SERVICE - Intelligent Post Caching and Prefetching
// ===========================================================================
// 
// This service provides:
// - In-memory caching of posts with configurable limits
// - Automatic prefetching of adjacent pages
// - Cache invalidation and cleanup
// - Thread-safe access to cached data
// ===========================================================================

import 'dart:async';
import '../models/post.dart';
import 'api_service.dart';

/// Singleton service for caching posts and prefetching adjacent pages
class PostCacheService {
  // Singleton pattern
  static final PostCacheService _instance = PostCacheService._internal();
  factory PostCacheService() => _instance;
  PostCacheService._internal();

  final ApiService _apiService = ApiService();
  
  // ===========================================================================
  // CACHE STORAGE
  // ===========================================================================
  
  /// Cache structure: key = "tags|filters|sortOrder|page|limit"
  final Map<String, _CacheEntry> _cache = {};
  
  /// Requests currently in progress (to avoid duplicate fetches)
  final Map<String, Completer<List<Post>>> _pendingRequests = {};
  
  /// Maximum number of cached pages
  static const int _maxCacheSize = 30;
  
  /// Cache entry TTL (time to live)
  static const Duration _cacheTTL = Duration(minutes: 15);
  
  /// Number of pages to prefetch ahead (increased for smoother navigation)
  static const int _prefetchAhead = 3;
  
  /// Number of pages to prefetch behind
  static const int _prefetchBehind = 1;

  // ===========================================================================
  // PUBLIC API
  // ===========================================================================
  
  /// Get posts for a specific page, using cache if available
  /// 
  /// [page] - Page number (1-based)
  /// [tags] - Search tags
  /// [filters] - Filter string
  /// [sortOrder] - Sort order (0-3)
  /// [limit] - Posts per page
  /// [prefetch] - Whether to prefetch adjacent pages (default: true)
  Future<List<Post>> getPosts({
    required int page,
    required String tags,
    String filters = '',
    int sortOrder = 0,
    int limit = 25,
    bool prefetch = true,
  }) async {
    final cacheKey = _buildCacheKey(tags, filters, sortOrder, page, limit);
    
    // Check if we have a valid cached entry
    final cached = _cache[cacheKey];
    if (cached != null && !cached.isExpired) {
      // Trigger prefetch in background (non-blocking)
      if (prefetch) {
        _prefetchAdjacentPages(page, tags, filters, sortOrder, limit);
      }
      return cached.posts;
    }
    
    // Check if there's already a request in progress for this key
    if (_pendingRequests.containsKey(cacheKey)) {
      return _pendingRequests[cacheKey]!.future;
    }
    
    // Create a new request
    final completer = Completer<List<Post>>();
    _pendingRequests[cacheKey] = completer;
    
    try {
      // Fetch from API
      final posts = await _fetchAndProcess(
        page: page,
        tags: tags,
        filters: filters,
        sortOrder: sortOrder,
        limit: limit,
      );
      
      // Store in cache
      _addToCache(cacheKey, posts);
      
      // Trigger prefetch in background (non-blocking)
      if (prefetch) {
        _prefetchAdjacentPages(page, tags, filters, sortOrder, limit);
      }
      
      completer.complete(posts);
      return posts;
    } catch (e) {
      completer.completeError(e);
      rethrow;
    } finally {
      _pendingRequests.remove(cacheKey);
    }
  }
  
  /// Check if a page is already cached
  bool isCached({
    required int page,
    required String tags,
    String filters = '',
    int sortOrder = 0,
    int limit = 25,
  }) {
    final cacheKey = _buildCacheKey(tags, filters, sortOrder, page, limit);
    final cached = _cache[cacheKey];
    return cached != null && !cached.isExpired;
  }
  
  /// Invalidate cache for specific search parameters
  void invalidateSearch({
    required String tags,
    String filters = '',
    int sortOrder = 0,
  }) {
    final keysToRemove = <String>[];
    final prefix = '$tags|$filters|$sortOrder|';
    
    for (final key in _cache.keys) {
      if (key.startsWith(prefix)) {
        keysToRemove.add(key);
      }
    }
    
    for (final key in keysToRemove) {
      _cache.remove(key);
    }
  }
  
  /// Clear all cache
  void clearAll() {
    _cache.clear();
    _pendingRequests.clear();
  }
  
  /// Get cache statistics for debugging
  Map<String, dynamic> getStats() {
    int validEntries = 0;
    int expiredEntries = 0;
    
    for (final entry in _cache.values) {
      if (entry.isExpired) {
        expiredEntries++;
      } else {
        validEntries++;
      }
    }
    
    return {
      'totalEntries': _cache.length,
      'validEntries': validEntries,
      'expiredEntries': expiredEntries,
      'pendingRequests': _pendingRequests.length,
    };
  }

  // ===========================================================================
  // PRIVATE METHODS
  // ===========================================================================
  
  /// Build a unique cache key for the given parameters
  String _buildCacheKey(String tags, String filters, int sortOrder, int page, int limit) {
    return '$tags|$filters|$sortOrder|$page|$limit';
  }
  
  /// Fetch posts from API and apply sorting
  Future<List<Post>> _fetchAndProcess({
    required int page,
    required String tags,
    required String filters,
    required int sortOrder,
    required int limit,
  }) async {
    final combinedTags = '$tags $filters'.trim();
    var posts = await _apiService.fetchPosts(
      page: page,
      tags: combinedTags,
      limit: limit,
    );
    
    // Apply client-side sorting
    switch (sortOrder) {
      case 0: // Newest (ID Descending)
        posts.sort((a, b) => b.id.compareTo(a.id));
        break;
      case 1: // Oldest (ID Ascending)
        posts.sort((a, b) => a.id.compareTo(b.id));
        break;
      case 2: // Score (Total Descending)
        posts.sort((a, b) => b.score.total.compareTo(a.score.total));
        break;
      case 3: // Favorites (FavCount Descending)
        posts.sort((a, b) => b.favCount.compareTo(a.favCount));
        break;
    }
    
    return posts;
  }
  
  /// Add entry to cache, cleaning up if needed
  void _addToCache(String key, List<Post> posts) {
    // Clean up expired entries first
    _cleanupExpired();
    
    // If still at max capacity, remove oldest entries
    while (_cache.length >= _maxCacheSize) {
      _removeOldestEntry();
    }
    
    _cache[key] = _CacheEntry(posts: posts, timestamp: DateTime.now());
  }
  
  /// Remove expired entries from cache
  void _cleanupExpired() {
    final keysToRemove = <String>[];
    
    for (final entry in _cache.entries) {
      if (entry.value.isExpired) {
        keysToRemove.add(entry.key);
      }
    }
    
    for (final key in keysToRemove) {
      _cache.remove(key);
    }
  }
  
  /// Remove the oldest cache entry
  void _removeOldestEntry() {
    if (_cache.isEmpty) return;
    
    String? oldestKey;
    DateTime? oldestTime;
    
    for (final entry in _cache.entries) {
      if (oldestTime == null || entry.value.timestamp.isBefore(oldestTime)) {
        oldestTime = entry.value.timestamp;
        oldestKey = entry.key;
      }
    }
    
    if (oldestKey != null) {
      _cache.remove(oldestKey);
    }
  }
  
  /// Prefetch adjacent pages in the background
  void _prefetchAdjacentPages(
    int currentPage,
    String tags,
    String filters,
    int sortOrder,
    int limit,
  ) {
    // Prefetch pages ahead
    for (int i = 1; i <= _prefetchAhead; i++) {
      final nextPage = currentPage + i;
      _prefetchPage(nextPage, tags, filters, sortOrder, limit);
    }
    
    // Prefetch pages behind (if not at start)
    for (int i = 1; i <= _prefetchBehind; i++) {
      final prevPage = currentPage - i;
      if (prevPage >= 1) {
        _prefetchPage(prevPage, tags, filters, sortOrder, limit);
      }
    }
  }
  
  /// Prefetch a single page (non-blocking, fire-and-forget)
  void _prefetchPage(int page, String tags, String filters, int sortOrder, int limit) {
    final cacheKey = _buildCacheKey(tags, filters, sortOrder, page, limit);
    
    // Skip if already cached or being fetched
    if (_cache.containsKey(cacheKey) && !_cache[cacheKey]!.isExpired) {
      return;
    }
    if (_pendingRequests.containsKey(cacheKey)) {
      return;
    }
    
    // Fire and forget - don't await
    getPosts(
      page: page,
      tags: tags,
      filters: filters,
      sortOrder: sortOrder,
      limit: limit,
      prefetch: false, // Don't recursively prefetch
    ).catchError((_) {
      // Silently ignore prefetch errors
      return <Post>[];
    });
  }
}

/// Internal class to represent a cache entry with timestamp
class _CacheEntry {
  final List<Post> posts;
  final DateTime timestamp;
  
  _CacheEntry({required this.posts, required this.timestamp});
  
  bool get isExpired {
    return DateTime.now().difference(timestamp) > PostCacheService._cacheTTL;
  }
}
