import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../home_view.dart';

class BrowseSetsView extends StatefulWidget {
  const BrowseSetsView({super.key});

  @override
  State<BrowseSetsView> createState() => _BrowseSetsViewState();
}

class _BrowseSetsViewState extends State<BrowseSetsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _sets = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _sortOrder = 'updated_at';

  @override
  void initState() {
    super.initState();
    _loadSets();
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
        _loadMoreSets();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _loadSets() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _sets = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/post_sets.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[name_matches]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _sets = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreSets() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/post_sets.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[name_matches]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _sets.addAll(data.cast<Map<String, dynamic>>());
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
    _loadSets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_sets')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_sets_hint'),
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
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() => _sortOrder = value);
              _loadSets();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'updated_at', child: Text(languageProvider.translate('sort_by_updated'))),
              PopupMenuItem(value: 'name', child: Text(languageProvider.translate('sort_by_name'))),
              PopupMenuItem(value: 'created_at', child: Text(languageProvider.translate('sort_by_date'))),
              PopupMenuItem(value: 'post_count', child: Text(languageProvider.translate('sort_by_count'))),
            ],
          ),
        ],
      ),
      body: _isLoading && _sets.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _sets.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _sets.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final set = _sets[index];
                final isPublic = set['is_public'] ?? true;
                final creatorName = set['creator_name'] ?? 'Unknown';

                return ListTile(
                  leading: Icon(
                    Icons.collections_bookmark,
                    color: isPublic ? Colors.blue : Colors.orange,
                  ),
                  title: Text(
                    (set['name'] ?? '').toString().replaceAll('_', ' '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('${languageProvider.translate('by')} $creatorName • ${set['post_count'] ?? 0} posts'),
                  trailing: isPublic 
                      ? null 
                      : const Icon(Icons.lock, size: 16, color: Colors.orange),
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeView(activeSearch: 'set:${set['shortname'] ?? set['id']}'),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
