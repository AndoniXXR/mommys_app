/// ===========================================================================
/// SEARCH TAGS SERVICE - Search History & Saved Searches Management
/// ===========================================================================
/// 
/// This service manages all search-related features including:
/// 
/// - Search history: Automatically saved recent searches
/// - Saved searches: User-managed bookmarked search queries
/// - Search settings: Preferences for history, suggestions, etc.
/// - Query modifiers: Auto-applied filters based on settings
/// 
/// Uses SharedPreferences for persistence and ChangeNotifier for reactivity.
/// Implemented as a singleton for global access throughout the app.
/// ===========================================================================

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Service for managing search history, saved searches, and search settings
/// Singleton pattern - use SearchTagsService() to get the instance
class SearchTagsService extends ChangeNotifier {
  // Singleton implementation
  static final SearchTagsService _instance = SearchTagsService._internal();
  factory SearchTagsService() => _instance;
  SearchTagsService._internal();

  // ===========================================================================
  // SETTINGS WITH DEFAULTS
  // ===========================================================================
  
  /// Whether to save search queries to history automatically
  bool _searchHistoryEnabled = true;
  
  /// Whether to show tag autocomplete suggestions while typing
  bool _searchSuggestionsEnabled = true;
  
  /// Whether to open search results in a new window/tab
  bool _continueSearchInNewWindow = true;
  
  /// Whether to restore last search when app opens
  bool _lastSearchOnAppOpen = true;
  
  /// Whether to open tag details in a new task/window
  bool _openTagsInNewTask = true;
  
  /// Whether to sort favorites by date (newest first)
  bool _organizeFavoritesByDate = true;
  
  /// Whether to sort tag results by most recent posts
  bool _showRecentTagsFirst = false;
  
  /// Whether to include Flash/SWF posts in results
  bool _includeFlashPosts = false;

  // ===========================================================================
  // STORAGE
  // ===========================================================================
  
  /// List of recent search queries (most recent first)
  List<String> _searchHistory = [];

  /// List of user-saved search queries
  List<SavedSearch> _savedSearches = [];

  // ===========================================================================
  // GETTERS
  // ===========================================================================
  
  bool get searchHistoryEnabled => _searchHistoryEnabled;
  bool get searchSuggestionsEnabled => _searchSuggestionsEnabled;
  bool get continueSearchInNewWindow => _continueSearchInNewWindow;
  bool get lastSearchOnAppOpen => _lastSearchOnAppOpen;
  bool get openTagsInNewTask => _openTagsInNewTask;
  bool get organizeFavoritesByDate => _organizeFavoritesByDate;
  bool get showRecentTagsFirst => _showRecentTagsFirst;
  bool get includeFlashPosts => _includeFlashPosts;
  
  /// Returns unmodifiable copy of search history
  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  
  /// Returns unmodifiable copy of saved searches
  List<SavedSearch> get savedSearches => List.unmodifiable(_savedSearches);
  
  /// The most recent search query performed
  String? _lastSearch;
  String? get lastSearch => _lastSearch;

  /// Initialize the service by loading saved settings
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load all settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _searchHistoryEnabled = prefs.getBool('search_history_enabled') ?? true;
    _searchSuggestionsEnabled = prefs.getBool('search_suggestions_enabled') ?? true;
    _continueSearchInNewWindow = prefs.getBool('continue_search_new_window') ?? true;
    _lastSearchOnAppOpen = prefs.getBool('last_search_on_app_open') ?? true;
    _openTagsInNewTask = prefs.getBool('open_tags_in_new_task') ?? true;
    _organizeFavoritesByDate = prefs.getBool('organize_favorites_by_date') ?? true;
    _showRecentTagsFirst = prefs.getBool('show_recent_tags_first') ?? false;
    _includeFlashPosts = prefs.getBool('include_flash_posts') ?? false;
    
    // Load search history
    _searchHistory = prefs.getStringList('search_history') ?? [];
    _lastSearch = prefs.getString('last_search');
    
    // Load saved searches
    await _loadSavedSearches();
    
    notifyListeners();
  }

  // Setters
  Future<void> setSearchHistoryEnabled(bool value) async {
    _searchHistoryEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('search_history_enabled', value);
    
    // If disabled, clear history
    if (!value) {
      await clearSearchHistory();
    }
    notifyListeners();
  }

  Future<void> setSearchSuggestionsEnabled(bool value) async {
    _searchSuggestionsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('search_suggestions_enabled', value);
    notifyListeners();
  }

  Future<void> setContinueSearchInNewWindow(bool value) async {
    _continueSearchInNewWindow = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('continue_search_new_window', value);
    notifyListeners();
  }

  Future<void> setLastSearchOnAppOpen(bool value) async {
    _lastSearchOnAppOpen = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('last_search_on_app_open', value);
    notifyListeners();
  }

  Future<void> setOpenTagsInNewTask(bool value) async {
    _openTagsInNewTask = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('open_tags_in_new_task', value);
    notifyListeners();
  }

  Future<void> setOrganizeFavoritesByDate(bool value) async {
    _organizeFavoritesByDate = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('organize_favorites_by_date', value);
    notifyListeners();
  }

  Future<void> setShowRecentTagsFirst(bool value) async {
    _showRecentTagsFirst = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_recent_tags_first', value);
    notifyListeners();
  }

  Future<void> setIncludeFlashPosts(bool value) async {
    _includeFlashPosts = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('include_flash_posts', value);
    notifyListeners();
  }

  /// Add a search to history
  Future<void> addToSearchHistory(String search) async {
    if (!_searchHistoryEnabled) return;
    
    final normalizedSearch = search.trim();
    if (normalizedSearch.isEmpty) return;
    
    // Remove if already exists (to move to top)
    _searchHistory.remove(normalizedSearch);
    
    // Add to beginning
    _searchHistory.insert(0, normalizedSearch);
    
    // Keep only last 50 searches
    if (_searchHistory.length > 50) {
      _searchHistory = _searchHistory.sublist(0, 50);
    }
    
    // Save
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('search_history', _searchHistory);
    
    // Also save as last search
    _lastSearch = normalizedSearch;
    await prefs.setString('last_search', normalizedSearch);
    
    notifyListeners();
  }

  /// Remove a search from history
  Future<void> removeFromSearchHistory(String search) async {
    _searchHistory.remove(search);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('search_history', _searchHistory);
    notifyListeners();
  }

  /// Clear all search history
  Future<void> clearSearchHistory() async {
    _searchHistory.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('search_history', []);
    notifyListeners();
  }

  /// Get the tags query modifier based on settings
  String getTagsQueryModifier() {
    String modifier = '';
    
    // If showing recent tags first, add order:id_desc
    if (_showRecentTagsFirst) {
      modifier += 'order:id_desc ';
    }
    
    // If not including flash posts, exclude them
    if (!_includeFlashPosts) {
      modifier += '-type:swf ';
    }
    
    return modifier.trim();
  }

  /// Get sort order for favorites
  String getFavoritesSortOrder() {
    return _organizeFavoritesByDate ? 'order:id_desc' : '';
  }

  // === Saved Searches Management ===

  /// Add a saved search
  Future<void> addSavedSearch(String name, String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) return;

    final savedSearch = SavedSearch(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim().isEmpty ? normalizedQuery : name.trim(),
      query: normalizedQuery,
      createdAt: DateTime.now(),
    );

    _savedSearches.insert(0, savedSearch);
    await _persistSavedSearches();
    notifyListeners();
  }

  /// Remove a saved search by id
  Future<void> removeSavedSearch(String id) async {
    _savedSearches.removeWhere((s) => s.id == id);
    await _persistSavedSearches();
    notifyListeners();
  }

  /// Update a saved search
  Future<void> updateSavedSearch(String id, String newName, String newQuery) async {
    final index = _savedSearches.indexWhere((s) => s.id == id);
    if (index == -1) return;

    _savedSearches[index] = SavedSearch(
      id: id,
      name: newName.trim(),
      query: newQuery.trim(),
      createdAt: _savedSearches[index].createdAt,
    );
    await _persistSavedSearches();
    notifyListeners();
  }

  /// Clear all saved searches
  Future<void> clearSavedSearches() async {
    _savedSearches.clear();
    await _persistSavedSearches();
    notifyListeners();
  }

  /// Reload saved searches from storage
  Future<void> reloadSavedSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSearchesJson = prefs.getStringList('saved_searches') ?? [];
    _savedSearches = savedSearchesJson
        .map((json) => SavedSearch.fromJson(jsonDecode(json)))
        .toList();
    notifyListeners();
  }

  Future<void> _persistSavedSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSearchesJson = _savedSearches
        .map((s) => jsonEncode(s.toJson()))
        .toList();
    await prefs.setStringList('saved_searches', savedSearchesJson);
  }

  Future<void> _loadSavedSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSearchesJson = prefs.getStringList('saved_searches') ?? [];
    _savedSearches = savedSearchesJson
        .map((json) => SavedSearch.fromJson(jsonDecode(json)))
        .toList();
  }
}

/// Model for saved searches
class SavedSearch {
  final String id;
  final String name;
  final String query;
  final DateTime createdAt;

  SavedSearch({
    required this.id,
    required this.name,
    required this.query,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'query': query,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavedSearch.fromJson(Map<String, dynamic> json) => SavedSearch(
    id: json['id'] as String,
    name: json['name'] as String,
    query: json['query'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
