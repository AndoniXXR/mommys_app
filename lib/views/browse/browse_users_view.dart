import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../user_profile_view.dart';

class BrowseUsersView extends StatefulWidget {
  const BrowseUsersView({super.key});

  @override
  State<BrowseUsersView> createState() => _BrowseUsersViewState();
}

class _BrowseUsersViewState extends State<BrowseUsersView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  String _searchQuery = '';
  String _sortOrder = 'post_upload_count';

  final Map<String, Color> _levelColors = {
    'Member': Colors.blue,
    'Privileged': Colors.green,
    'Former Staff': Colors.purple,
    'Janitor': Colors.orange,
    'Moderator': Colors.red,
    'Admin': Colors.red,
  };

  @override
  void initState() {
    super.initState();
    _loadUsers();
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
        _loadMoreUsers();
      }
    }
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) return 'https://e926.net';
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  String _getLevelName(int level) {
    switch (level) {
      case 10: return 'Restricted';
      case 20: return 'Member';
      case 30: return 'Privileged';
      case 32: return 'Former Staff';
      case 35: return 'Janitor';
      case 40: return 'Moderator';
      case 50: return 'Admin';
      default: return 'Unknown';
    }
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _page = 1;
      _users = [];
    });

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/users.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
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
          _users = data.cast<Map<String, dynamic>>();
          _hasMore = data.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreUsers() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    _page++;

    try {
      final baseUrl = await _getBaseUrl();
      String url = '$baseUrl/users.json?limit=50&page=$_page&search[order]=$_sortOrder';
      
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
          _users.addAll(data.cast<Map<String, dynamic>>());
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
    _loadUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('browse_users')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_users_hint'),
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
              _loadUsers();
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'post_upload_count', child: Text(languageProvider.translate('sort_by_uploads'))),
              PopupMenuItem(value: 'name', child: Text(languageProvider.translate('sort_by_name'))),
              PopupMenuItem(value: 'created_at', child: Text(languageProvider.translate('sort_by_date'))),
              PopupMenuItem(value: 'level', child: Text(languageProvider.translate('sort_by_level'))),
            ],
          ),
        ],
      ),
      body: _isLoading && _users.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController,
              itemCount: _users.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _users.length) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }

                final user = _users[index];
                final name = user['name'] ?? '';
                final level = user['level'] ?? 20;
                final levelName = _getLevelName(level);
                final levelColor = _levelColors[levelName] ?? Colors.grey;
                final uploads = user['post_upload_count'] ?? 0;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: levelColor,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(name),
                  subtitle: Text('$uploads ${languageProvider.translate('uploads')}'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: levelColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      levelName,
                      style: TextStyle(color: levelColor, fontSize: 12),
                    ),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UserProfileView(username: name),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
