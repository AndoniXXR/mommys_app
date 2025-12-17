import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../home_view.dart';

class BrowseTagsView extends StatefulWidget {
  const BrowseTagsView({super.key});

  @override
  State<BrowseTagsView> createState() => _BrowseTagsViewState();
}

class _BrowseTagsViewState extends State<BrowseTagsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _tags = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _selectedCategory = 'all';
  String _sortOrder = 'count';

  final Map<int, String> _categoryNames = {
    0: 'general',
    1: 'artist',
    3: 'copyright',
    4: 'character',
    5: 'species',
    6: 'invalid',
    7: 'meta',
    8: 'lore',
  };

  final Map<int, Color> _categoryColors = {
    0: Colors.blue,
    1: Colors.orange,
    3: Colors.purple,
    4: Colors.green,
    5: Colors.red,
    6: Colors.grey,
    7: Colors.teal,
    8: Colors.brown,
  };

  @override
  void initState() {
    super.initState();
    _loadTags();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMoreTags();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _loadTags() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _tags = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/tags.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[name_matches]=*$_searchQuery*';
      }
      if (_selectedCategory != 'all') {
        url += '&search[category]=$_selectedCategory';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _tags = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreTags() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/tags.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[name_matches]=*$_searchQuery*';
      }
      if (_selectedCategory != 'all') {
        url += '&search[category]=$_selectedCategory';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _tags.addAll(data.cast<Map<String, dynamic>>());
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _onSearch(String query) {
    _searchQuery = query;
    _loadTags();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_tags')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_tags_hint'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onSubmitted: _onSearch,
            ),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() => _selectedCategory = value);
              _loadTags();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'all', child: Text(languageProvider.translate('all'))),
              PopupMenuItem(value: '0', child: Text(languageProvider.translate('general'))),
              PopupMenuItem(value: '1', child: Text(languageProvider.translate('artist'))),
              PopupMenuItem(value: '3', child: Text(languageProvider.translate('copyright'))),
              PopupMenuItem(value: '4', child: Text(languageProvider.translate('character'))),
              PopupMenuItem(value: '5', child: Text(languageProvider.translate('species'))),
              PopupMenuItem(value: '7', child: Text(languageProvider.translate('meta'))),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() => _sortOrder = value);
              _loadTags();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'count', child: Text(languageProvider.translate('sort_by_count'))),
              PopupMenuItem(value: 'name', child: Text(languageProvider.translate('sort_by_name'))),
              PopupMenuItem(value: 'date', child: Text(languageProvider.translate('sort_by_date'))),
            ],
          ),
        ],
      ),
      body: _isLoading && _tags.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _tags.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _tags.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final tag = _tags[index];
                final category = tag['category'] as int? ?? 0;
                final categoryName = _categoryNames[category] ?? 'unknown';
                final categoryColor = _categoryColors[category] ?? Colors.grey;

                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: categoryColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      categoryName,
                      style: TextStyle(color: categoryColor, fontSize: 12),
                    ),
                  ),
                  title: Text(tag['name'] ?? ''),
                  trailing: Text(
                    '${tag['post_count'] ?? 0}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeView(activeSearch: tag['name']),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
