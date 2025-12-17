import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../wiki_view.dart';

class BrowseWikiView extends StatefulWidget {
  const BrowseWikiView({super.key});

  @override
  State<BrowseWikiView> createState() => _BrowseWikiViewState();
}

class _BrowseWikiViewState extends State<BrowseWikiView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _wikiPages = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _sortOrder = 'updated_at';

  @override
  void initState() {
    super.initState();
    _loadWikiPages();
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
        _loadMoreWikiPages();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _loadWikiPages() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _wikiPages = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/wiki_pages.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[title]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _wikiPages = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreWikiPages() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/wiki_pages.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
      if (_searchQuery.isNotEmpty) {
        url += '&search[title]=*$_searchQuery*';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'App621/1.0.0 (by Loona on e621)'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _wikiPages.addAll(data.cast<Map<String, dynamic>>());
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
    _loadWikiPages();
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_wiki')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_wiki_hint'),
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
              _loadWikiPages();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'updated_at', child: Text(languageProvider.translate('sort_by_updated'))),
              PopupMenuItem(value: 'title', child: Text(languageProvider.translate('sort_by_name'))),
              PopupMenuItem(value: 'created_at', child: Text(languageProvider.translate('sort_by_date'))),
            ],
          ),
        ],
      ),
      body: _isLoading && _wikiPages.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _wikiPages.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _wikiPages.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final wiki = _wikiPages[index];
                final title = (wiki['title'] ?? '').toString().replaceAll('_', ' ');
                final body = wiki['body'] ?? '';
                final isLocked = wiki['is_locked'] ?? false;

                return ListTile(
                  leading: Icon(
                    Icons.menu_book,
                    color: isLocked ? Colors.orange : Colors.blue,
                  ),
                  title: Text(title),
                  subtitle: Text(
                    body.toString().replaceAll('\n', ' '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLocked) const Icon(Icons.lock, size: 16, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text(
                        _formatDate(wiki['updated_at']),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => WikiView(tagName: wiki['title'] ?? ''),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
