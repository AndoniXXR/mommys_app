import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../home_view.dart';

class BrowsePoolsView extends StatefulWidget {
  const BrowsePoolsView({super.key});

  @override
  State<BrowsePoolsView> createState() => _BrowsePoolsViewState();
}

class _BrowsePoolsViewState extends State<BrowsePoolsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _pools = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _sortOrder = 'updated_at';
  String _category = 'all';

  @override
  void initState() {
    super.initState();
    _loadPools();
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
        _loadMorePools();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _loadPools() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _pools = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/pools.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[name_matches]=*$_searchQuery*';
      }
      if (_category != 'all') {
        url += '&search[category]=$_category';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _pools = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMorePools() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/pools.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[name_matches]=*$_searchQuery*';
      }
      if (_category != 'all') {
        url += '&search[category]=$_category';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _pools.addAll(data.cast<Map<String, dynamic>>());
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
    _loadPools();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_pools')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_pools_hint'),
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
              setState(() => _category = value);
              _loadPools();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'all', child: Text(languageProvider.translate('all'))),
              PopupMenuItem(value: 'series', child: Text(languageProvider.translate('series'))),
              PopupMenuItem(value: 'collection', child: Text(languageProvider.translate('collection'))),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() => _sortOrder = value);
              _loadPools();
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
      body: _isLoading && _pools.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _pools.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _pools.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final pool = _pools[index];
                final category = pool['category'] ?? 'series';
                final isActive = pool['is_active'] ?? true;

                return ListTile(
                  leading: Icon(
                    category == 'series' ? Icons.video_library : Icons.collections,
                    color: isActive ? Colors.green : Colors.grey,
                  ),
                  title: Text(
                    (pool['name'] ?? '').toString().replaceAll('_', ' '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('${pool['post_count'] ?? 0} posts'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: category == 'series' ? Colors.blue.withOpacity(0.2) : Colors.purple.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: category == 'series' ? Colors.blue : Colors.purple,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeView(activeSearch: 'pool:${pool['id']}'),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
