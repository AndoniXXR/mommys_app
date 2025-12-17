import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../home_view.dart';

class BrowseArtistsView extends StatefulWidget {
  const BrowseArtistsView({super.key});

  @override
  State<BrowseArtistsView> createState() => _BrowseArtistsViewState();
}

class _BrowseArtistsViewState extends State<BrowseArtistsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _artists = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _sortOrder = 'post_count';

  @override
  void initState() {
    super.initState();
    _loadArtists();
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
        _loadMoreArtists();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _loadArtists() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _artists = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/artists.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[any_name_matches]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _artists = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreArtists() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/artists.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[any_name_matches]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _artists.addAll(data.cast<Map<String, dynamic>>());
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
    _loadArtists();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_artists')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_artists_hint'),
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
              _loadArtists();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'post_count', child: Text(languageProvider.translate('sort_by_count'))),
              PopupMenuItem(value: 'name', child: Text(languageProvider.translate('sort_by_name'))),
              PopupMenuItem(value: 'updated_at', child: Text(languageProvider.translate('sort_by_updated'))),
            ],
          ),
        ],
      ),
      body: _isLoading && _artists.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _artists.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _artists.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final artist = _artists[index];
                final isActive = artist['is_active'] ?? true;
                final otherNames = (artist['other_names'] as List?)?.join(', ') ?? '';

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isActive ? Colors.orange : Colors.grey,
                    child: const Icon(Icons.brush, color: Colors.white),
                  ),
                  title: Text(artist['name'] ?? ''),
                  subtitle: otherNames.isNotEmpty 
                      ? Text(otherNames, maxLines: 1, overflow: TextOverflow.ellipsis)
                      : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            languageProvider.translate('inactive'),
                            style: const TextStyle(color: Colors.red, fontSize: 10),
                          ),
                        ),
                    ],
                  ),
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeView(activeSearch: artist['name']),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
