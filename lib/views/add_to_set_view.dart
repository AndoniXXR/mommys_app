import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../main.dart';

class AddToSetView extends StatefulWidget {
  final Post post;

  const AddToSetView({super.key, required this.post});

  @override
  State<AddToSetView> createState() => _AddToSetViewState();
}

class _AddToSetViewState extends State<AddToSetView> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;
  
  List<Map<String, dynamic>> _ownedSets = [];
  List<Map<String, dynamic>> _maintainedSets = [];
  List<Map<String, dynamic>> _filteredOwnedSets = [];
  List<Map<String, dynamic>> _filteredMaintainedSets = [];
  
  bool _isLoading = true;
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  Set<int> _addingSets = {}; // Track which sets are currently being processed

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(_filterSets);
    _loadSets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _filterSets() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredOwnedSets = List.from(_ownedSets);
        _filteredMaintainedSets = List.from(_maintainedSets);
      } else {
        _filteredOwnedSets = _ownedSets.where((set) {
          final name = (set['name'] as String? ?? '').toLowerCase();
          final shortname = (set['shortname'] as String? ?? '').toLowerCase();
          return name.contains(query) || shortname.contains(query);
        }).toList();
        _filteredMaintainedSets = _maintainedSets.where((set) {
          final name = (set['name'] as String? ?? '').toLowerCase();
          final shortname = (set['shortname'] as String? ?? '').toLowerCase();
          return name.contains(query) || shortname.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _loadSets() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final setsData = await _apiService.fetchUserSetsForSelect();
      if (mounted) {
        setState(() {
          _ownedSets = List<Map<String, dynamic>>.from(setsData['Owned'] ?? []);
          _maintainedSets = List<Map<String, dynamic>>.from(setsData['Maintained'] ?? []);
          _filteredOwnedSets = List.from(_ownedSets);
          _filteredMaintainedSets = List.from(_maintainedSets);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _addToSet(int setId, String setName) async {
    setState(() => _addingSets.add(setId));

    try {
      final success = await _apiService.addPostToSet(setId, widget.post.id);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${languageProvider.translate('added_to_set')}: $setName',
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(languageProvider.translate('add_to_set_failed')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${languageProvider.translate('error')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _addingSets.remove(setId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('add_to_set')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.folder_outlined),
              text: '${languageProvider.translate('owned_sets')} (${_ownedSets.length})',
            ),
            Tab(
              icon: const Icon(Icons.folder_shared_outlined),
              text: '${languageProvider.translate('maintained_sets')} (${_maintainedSets.length})',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('search_sets'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
            ),
          ),
          
          // Content
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(languageProvider.translate('loading_sets')),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                languageProvider.translate('error_loading_sets'),
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadSets,
                icon: const Icon(Icons.refresh),
                label: Text(languageProvider.translate('retry')),
              ),
            ],
          ),
        ),
      );
    }

    if (_ownedSets.isEmpty && _maintainedSets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_off_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('no_sets_found'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                languageProvider.translate('no_sets_desc'),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _buildSetsList(_filteredOwnedSets, isOwned: true),
        _buildSetsList(_filteredMaintainedSets, isOwned: false),
      ],
    );
  }

  Widget _buildSetsList(List<Map<String, dynamic>> sets, {required bool isOwned}) {
    if (sets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isOwned ? Icons.folder_outlined : Icons.folder_shared_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              _searchController.text.isNotEmpty
                  ? languageProvider.translate('no_matching_sets')
                  : (isOwned 
                      ? languageProvider.translate('no_owned_sets')
                      : languageProvider.translate('no_maintained_sets')),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSets,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        itemCount: sets.length,
        itemBuilder: (context, index) {
          final set = sets[index];
          return _buildSetCard(set);
        },
      ),
    );
  }

  Widget _buildSetCard(Map<String, dynamic> set) {
    final id = set['id'] as int? ?? 0;
    final name = set['name'] as String? ?? 'Unknown';
    final shortname = set['shortname'] as String? ?? '';
    final postCount = set['post_count'] as int? ?? 0;
    final isPublic = set['is_public'] as bool? ?? true;
    final isAdding = _addingSets.contains(id);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: isAdding ? null : () => _addToSet(id, name),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isPublic ? Icons.folder_outlined : Icons.folder_special_outlined,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (shortname.isNotEmpty)
                      Text(
                        shortname,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$postCount ${postCount == 1 ? 'post' : 'posts'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (!isPublic) ...[
                          const SizedBox(width: 12),
                          Icon(
                            Icons.lock_outline,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            languageProvider.translate('private'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (isAdding)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _addToSet(id, name),
                  tooltip: languageProvider.translate('add_to_set'),
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
