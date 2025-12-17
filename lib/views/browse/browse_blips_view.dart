import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';

class BrowseBlipsView extends StatefulWidget {
  const BrowseBlipsView({super.key});

  @override
  State<BrowseBlipsView> createState() => _BrowseBlipsViewState();
}

class _BrowseBlipsViewState extends State<BrowseBlipsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _blips = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _sortOrder = 'id_desc';

  @override
  void initState() {
    super.initState();
    _loadBlips();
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
        _loadMoreBlips();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _loadBlips() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _blips = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/blips.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[body_matches]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _blips = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreBlips() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/blips.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[body_matches]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _blips.addAll(data.cast<Map<String, dynamic>>());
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
    _loadBlips();
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      
      if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h';
      } else if (diff.inDays < 7) {
        return '${diff.inDays}d';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_blips')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_blips_hint'),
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
              _loadBlips();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'id_desc', child: Text(languageProvider.translate('newest_first'))),
              PopupMenuItem(value: 'id_asc', child: Text(languageProvider.translate('oldest_first'))),
            ],
          ),
        ],
      ),
      body: _isLoading && _blips.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _blips.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _blips.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final blip = _blips[index];
                final body = blip['body'] ?? '';
                final creatorName = blip['creator_name'] ?? 'Anonymous';
                final isHidden = blip['is_hidden'] ?? false;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              child: Text(
                                creatorName.isNotEmpty ? creatorName[0].toUpperCase() : '?',
                                style: const TextStyle(color: Colors.white, fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    creatorName,
                                    style: Theme.of(context).textTheme.titleSmall,
                                  ),
                                  Text(
                                    _formatDate(blip['created_at']),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (isHidden)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  languageProvider.translate('hidden'),
                                  style: const TextStyle(color: Colors.red, fontSize: 10),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(body),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
