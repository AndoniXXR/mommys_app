import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../../services/api_service.dart';

class BlacklistView extends StatefulWidget {
  const BlacklistView({super.key});

  @override
  State<BlacklistView> createState() => _BlacklistViewState();
}

class _BlacklistViewState extends State<BlacklistView> {
  final ApiService _apiService = ApiService();
  final TextEditingController _tagController = TextEditingController();
  List<String> _blacklistedTags = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadBlacklist();
  }

  Future<void> _loadBlacklist() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('username');
      
      if (username == null || username.isEmpty) {
        throw Exception(languageProvider.translate('login_required'));
      }

      final userInfo = await _apiService.fetchUserInfo(username);
      if (userInfo != null && userInfo.containsKey('blacklisted_tags')) {
        final tagsString = userInfo['blacklisted_tags'] as String;
        setState(() {
          _blacklistedTags = tagsString.split('\n').where((t) => t.trim().isNotEmpty).toList();
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateBlacklist() async {
    // Note: The e621 API documentation for updating user blacklist is usually via updating the user profile.
    // However, since we don't have a direct 'updateUser' method in ApiService yet, and updating user profile
    // can be complex (requires password/api key and specific params), we might need to implement it.
    // For now, we will simulate the UI update and show a message that server sync is pending implementation
    // or try to implement a basic update if possible.
    
    // Actually, let's implement a basic local update for now or try to call an API if we can add it.
    // Given the constraints, I'll add a method to ApiService to update user info if possible, 
    // but for this step I'll focus on the UI and local state management, 
    // assuming the API service will be updated to handle the PUT request.
    
    // For this specific task, I will just update the local list and show a snackbar 
    // saying "Saved locally" or similar if I can't hit the API.
    // But the user asked to "poder agregar los que el quiera", implying persistence.
    
    // Let's try to implement the API call in ApiService first.
  }

  void _addTag() {
    final tag = _tagController.text.trim();
    if (tag.isNotEmpty && !_blacklistedTags.contains(tag)) {
      setState(() {
        _blacklistedTags.add(tag);
        _tagController.clear();
      });
      // In a real app, we would trigger a save here
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _blacklistedTags.remove(tag);
    });
    // Trigger save
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('blacklist')),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () {
               ScaffoldMessenger.of(context).showSnackBar(
                 const SnackBar(content: Text("Saving not fully implemented yet (requires API update)")),
               );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagController,
                    decoration: InputDecoration(
                      labelText: languageProvider.translate('add_tag'),
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _addTag(),
                  ),
                ),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addTag,
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(child: Text(_errorMessage!))
                    : ListView.builder(
                        itemCount: _blacklistedTags.length,
                        itemBuilder: (context, index) {
                          final tag = _blacklistedTags[index];
                          return ListTile(
                            title: Text(tag),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _removeTag(tag),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
