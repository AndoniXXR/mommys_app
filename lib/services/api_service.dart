import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/post.dart';
import '../models/wiki_page.dart';
import '../models/comment.dart';

class ApiService {
  static const String _e621Url = 'https://e621.net';
  static const String _e926Url = 'https://e926.net';
  static const String _userAgent = 'App621/0.0.1 (by Loona on e621)';

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) {
      return _e926Url;
    }
    return prefs.getString('selected_host') ?? _e621Url;
  }

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('username');
    final apiKey = prefs.getString('api_key');
    
    final headers = {'User-Agent': _userAgent};
    
    if (username != null && apiKey != null && username.isNotEmpty && apiKey.isNotEmpty) {
      String basicAuth = 'Basic ${base64Encode(utf8.encode('$username:$apiKey'))}';
      headers['Authorization'] = basicAuth;
    }
    
    return headers;
  }

  Future<List<Post>> fetchPosts({int page = 1, String tags = '', int limit = 25}) async {
    final queryParameters = {
      'limit': limit.toString(),
      'page': page.toString(),
    };
    if (tags.isNotEmpty) {
      queryParameters['tags'] = tags;
    }

    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/posts.json').replace(queryParameters: queryParameters);
    final headers = await _getHeaders();

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);
      final List<dynamic> postsJson = data['posts'];
      return postsJson.map((json) => Post.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load posts: ${response.statusCode}');
    }
  }

  Future<WikiPage?> fetchWikiPage(String title) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/wiki_pages.json?search[title]=$title');
    final headers = await _getHeaders();

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      if (data.isNotEmpty) {
        return WikiPage.fromJson(data.first);
      }
      return null;
    } else {
      throw Exception('Failed to load wiki page: ${response.statusCode}');
    }
  }

  Future<List<String>> fetchTags(String query) async {
    if (query.isEmpty) return [];
    
    // Search for tags starting with the query
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/tags.json?search[name_matches]=$query*&search[order]=count&limit=10');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map<String>((tag) => tag['name'] as String).toList();
      }
    } catch (e) {
      // Fail silently for autocomplete
      print('Error fetching tags: $e');
    }
    return [];
  }

  Future<List<Comment>> fetchComments(int postId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/comments.json?search[post_id]=$postId');
    final headers = await _getHeaders();

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final dynamic data = json.decode(response.body);
      
      if (data is List) {
         return data.map((json) => Comment.fromJson(json)).toList();
      } else if (data is Map && data.containsKey('comments')) {
         return (data['comments'] as List).map((json) => Comment.fromJson(json)).toList();
      }
      return [];
    } else {
      throw Exception('Failed to load comments: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>?> fetchUserInfo(String username) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/users.json?search[name_matches]=$username');
    final headers = await _getHeaders();

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      if (data.isNotEmpty) {
        return data.first as Map<String, dynamic>;
      }
      return null;
    } else {
      throw Exception('Failed to load user info: ${response.statusCode}');
    }
  }

  /// Vote on a post (1 for upvote, -1 for downvote)
  Future<bool> votePost(int postId, int score) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/posts/$postId/votes.json');
    final headers = await _getHeaders();
    headers['Content-Type'] = 'application/x-www-form-urlencoded';

    try {
      final response = await http.post(
        uri,
        headers: headers,
        body: {'score': score.toString(), 'no_unvote': 'false'},
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error voting on post: $e');
      return false;
    }
  }

  /// Add post to favorites
  Future<bool> favoritePost(int postId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/favorites.json');
    final headers = await _getHeaders();
    headers['Content-Type'] = 'application/x-www-form-urlencoded';

    try {
      final response = await http.post(
        uri,
        headers: headers,
        body: {'post_id': postId.toString()},
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error adding to favorites: $e');
      return false;
    }
  }

  /// Remove post from favorites
  Future<bool> unfavoritePost(int postId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/favorites/$postId.json');
    final headers = await _getHeaders();

    try {
      final response = await http.delete(uri, headers: headers);
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Error removing from favorites: $e');
      return false;
    }
  }

  /// Get a random post
  Future<Post?> getRandomPost() async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/posts.json?tags=order:random&limit=1');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> postsJson = data['posts'];
        if (postsJson.isNotEmpty) {
          return Post.fromJson(postsJson.first);
        }
      }
      return null;
    } catch (e) {
      print('Error fetching random post: $e');
      return null;
    }
  }

  /// Fetch notes for a post
  Future<List<Map<String, dynamic>>> fetchNotes(int postId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/notes.json?search[post_id]=$postId&search[is_active]=true');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final dynamic data = json.decode(response.body);
        
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        } else if (data is Map && data.containsKey('notes')) {
          return (data['notes'] as List).cast<Map<String, dynamic>>();
        }
        return [];
      }
      return [];
    } catch (e) {
      print('Error fetching notes: $e');
      return [];
    }
  }

  /// Fetch user's post sets (owned and maintained)
  Future<Map<String, List<Map<String, dynamic>>>> fetchUserSetsForSelect() async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/post_sets/for_select.json');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final dynamic data = json.decode(response.body);
        
        if (data is Map) {
          final Map<String, List<Map<String, dynamic>>> result = {};
          
          // Parse Owned sets
          if (data.containsKey('Owned') && data['Owned'] is List) {
            result['Owned'] = [];
            final owned = data['Owned'] as List;
            for (var i = 0; i < owned.length; i += 2) {
              if (i + 1 < owned.length) {
                result['Owned']!.add({
                  'name': owned[i].toString(),
                  'id': owned[i + 1],
                });
              }
            }
          }
          
          // Parse Maintained sets
          if (data.containsKey('Maintained') && data['Maintained'] is List) {
            result['Maintained'] = [];
            final maintained = data['Maintained'] as List;
            for (var i = 0; i < maintained.length; i += 2) {
              if (i + 1 < maintained.length) {
                result['Maintained']!.add({
                  'name': maintained[i].toString(),
                  'id': maintained[i + 1],
                });
              }
            }
          }
          
          return result;
        }
        return {};
      }
      return {};
    } catch (e) {
      print('Error fetching user sets: $e');
      return {};
    }
  }

  /// Add a post to a set
  Future<bool> addPostToSet(int setId, int postId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/post_sets/$setId/add_posts.json');
    final headers = await _getHeaders();
    headers['Content-Type'] = 'application/x-www-form-urlencoded';

    try {
      final response = await http.post(
        uri,
        headers: headers,
        body: 'post_ids[]=$postId',
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error adding post to set: $e');
      return false;
    }
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('username');
    final apiKey = prefs.getString('api_key');
    return username != null && apiKey != null && username.isNotEmpty && apiKey.isNotEmpty;
  }

  /// Update a post
  Future<bool> updatePost({
    required int postId,
    String? tagString,
    String? tagStringDiff,
    String? rating,
    String? source,
    String? description,
    int? parentId,
    String? editReason,
  }) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/posts/$postId.json');
    final headers = await _getHeaders();
    headers['Content-Type'] = 'application/x-www-form-urlencoded';

    final Map<String, String> body = {};
    
    if (tagString != null && tagString.isNotEmpty) {
      body['post[tag_string]'] = tagString;
    }
    if (tagStringDiff != null && tagStringDiff.isNotEmpty) {
      body['post[tag_string_diff]'] = tagStringDiff;
    }
    if (rating != null && rating.isNotEmpty) {
      body['post[rating]'] = rating;
    }
    if (source != null) {
      body['post[source]'] = source;
    }
    if (description != null) {
      body['post[description]'] = description;
    }
    if (parentId != null) {
      body['post[parent_id]'] = parentId.toString();
    }
    if (editReason != null && editReason.isNotEmpty) {
      body['post[edit_reason]'] = editReason;
    }

    try {
      final response = await http.patch(
        uri,
        headers: headers,
        body: body,
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Error updating post: $e');
      return false;
    }
  }

  /// Fetch a single post by ID
  Future<Post?> fetchPost(int postId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/posts/$postId.json');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return Post.fromJson(data['post']);
      }
      return null;
    } catch (e) {
      print('Error fetching post: $e');
      return null;
    }
  }

  /// Fetch pool information by ID
  Future<Map<String, dynamic>?> fetchPool(int poolId) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/pools/$poolId.json');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error fetching pool: $e');
      return null;
    }
  }

  /// Fetch posts from a pool by pool ID
  Future<List<Post>> fetchPoolPosts(int poolId, {int page = 1, int limit = 75}) async {
    final baseUrl = await _getBaseUrl();
    final uri = Uri.parse('$baseUrl/posts.json?tags=pool:$poolId&limit=$limit&page=$page');
    final headers = await _getHeaders();

    try {
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> postsJson = data['posts'];
        return postsJson.map((json) => Post.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching pool posts: $e');
      return [];
    }
  }
}
