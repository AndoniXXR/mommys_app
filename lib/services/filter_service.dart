/// ===========================================================================
/// FILTER SERVICE - Post Filtering & Sorting Management
/// ===========================================================================
/// 
/// This service manages the post filtering system, allowing users to:
/// 
/// - Filter by rating (Explicit, Questionable, Safe)
/// - Filter by post type (Images, Videos, GIFs, All)
/// - Sort results (Newest, Oldest, Score, Favorites)
/// 
/// Filters are converted to e621 API query syntax and appended to searches.
/// Settings are persisted via SharedPreferences.
/// ===========================================================================

import 'package:shared_preferences/shared_preferences.dart';

/// Service for managing post filters and sort order
/// Singleton pattern - use FilterService() to get the instance
class FilterService {
  // Singleton implementation
  static final FilterService _instance = FilterService._internal();
  factory FilterService() => _instance;
  FilterService._internal();

  // ===========================================================================
  // RATING FILTERS
  // ===========================================================================
  
  /// Show posts rated 'e' (explicit/adult content)
  bool showExplicit = true;
  
  /// Show posts rated 'q' (questionable content)
  bool showQuestionable = true;
  
  /// Show posts rated 's' (safe for work)
  bool showSafe = true;

  // ===========================================================================
  // POST TYPE FILTER
  // ===========================================================================
  
  /// Post type filter:
  /// 0 = All types
  /// 1 = Images only (jpg, png)
  /// 2 = Videos only (webm, mp4)
  /// 3 = GIFs only (animated)
  int postType = 0;

  // ===========================================================================
  // SORT ORDER
  // ===========================================================================
  
  /// Sort order for results:
  /// 0 = Newest first (default)
  /// 1 = Oldest first
  /// 2 = Highest score first
  /// 3 = Most favorites first
  int sortOrder = 0;

  /// Load filter settings from SharedPreferences
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    showExplicit = prefs.getBool('filter_explicit') ?? true;
    showQuestionable = prefs.getBool('filter_questionable') ?? true;
    showSafe = prefs.getBool('filter_safe') ?? true;
    postType = prefs.getInt('filter_type') ?? 0;
    sortOrder = prefs.getInt('filter_sort') ?? 0;
  }

  /// Save filter settings to SharedPreferences
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('filter_explicit', showExplicit);
    await prefs.setBool('filter_questionable', showQuestionable);
    await prefs.setBool('filter_safe', showSafe);
    await prefs.setInt('filter_type', postType);
    await prefs.setInt('filter_sort', sortOrder);
  }

  /// Build the filter query string for the e621 API
  /// Returns space-separated filter tags to append to search
  String getFilterString() {
    List<String> parts = [];

    // Rating exclusions (exclude if unchecked)
    // If all are checked, no filter needed (usually).
    // If some are unchecked, we exclude them.
    if (!showExplicit) parts.add('-rating:explicit');
    if (!showQuestionable) parts.add('-rating:questionable');
    if (!showSafe) parts.add('-rating:safe');

    // Type filter
    switch (postType) {
      case 1: // Only Images (No animations)
        parts.add('-type:webm');
        parts.add('-type:gif');
        parts.add('-type:swf');
        break;
      case 2: // Only Videos
        parts.add('type:webm');
        break;
      case 3: // Only Gifs
        parts.add('type:gif');
        break;
    }

    // Sort is handled client-side per user request
    
    return parts.join(' ');
  }
}
