import 'package:flutter/material.dart';
import '../services/search_tags_service.dart';
import '../main.dart';

class SavedSearchesView extends StatefulWidget {
  final Function(String) onSearchSelected;

  const SavedSearchesView({
    super.key,
    required this.onSearchSelected,
  });

  @override
  State<SavedSearchesView> createState() => _SavedSearchesViewState();
}

class _SavedSearchesViewState extends State<SavedSearchesView> {
  final SearchTagsService _searchTagsService = SearchTagsService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _searchTagsService.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    _searchTagsService.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);
    await _searchTagsService.reloadSavedSearches();
    setState(() => _isLoading = false);
  }

  void _showAddDialog() {
    final nameController = TextEditingController();
    final queryController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('saved_searches_add_title')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('saved_searches_name'),
                hintText: languageProvider.translate('saved_searches_name_hint'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: queryController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('saved_searches_query'),
                hintText: languageProvider.translate('saved_searches_query_hint'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              if (queryController.text.trim().isNotEmpty) {
                await _searchTagsService.addSavedSearch(
                  nameController.text,
                  queryController.text,
                );
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text(languageProvider.translate('save')),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(SavedSearch search) {
    final nameController = TextEditingController(text: search.name);
    final queryController = TextEditingController(text: search.query);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('saved_searches_edit_title')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('saved_searches_name'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: queryController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('saved_searches_query'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              if (queryController.text.trim().isNotEmpty) {
                await _searchTagsService.updateSavedSearch(
                  search.id,
                  nameController.text,
                  queryController.text,
                );
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text(languageProvider.translate('save')),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(SavedSearch search) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('saved_searches_delete_title')),
        content: Text(languageProvider.translate('saved_searches_delete_message').replaceAll('{0}', search.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () async {
              await _searchTagsService.removeSavedSearch(search.id);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(languageProvider.translate('delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedSearches = _searchTagsService.savedSearches;
    final searchHistory = _searchTagsService.searchHistory;

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('saved_searches_title')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: languageProvider.translate('saved_searches_refresh'),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddDialog,
            tooltip: languageProvider.translate('saved_searches_add'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                // Saved Searches Section
                if (savedSearches.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      languageProvider.translate('saved_searches_saved_section'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  ...savedSearches.map((search) => ListTile(
                        leading: const Icon(Icons.bookmark),
                        title: Text(search.name),
                        subtitle: Text(
                          search.query,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                _showEditDialog(search);
                                break;
                              case 'delete':
                                _showDeleteConfirmation(search);
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                leading: const Icon(Icons.edit),
                                title: Text(languageProvider.translate('edit')),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                leading: const Icon(Icons.delete, color: Colors.red),
                                title: Text(languageProvider.translate('delete'), style: const TextStyle(color: Colors.red)),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onSearchSelected(search.query);
                        },
                      )),
                  const Divider(),
                ],

                // Search History Section
                if (searchHistory.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          languageProvider.translate('saved_searches_history_section'),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(languageProvider.translate('saved_searches_clear_history_title')),
                                content: Text(languageProvider.translate('saved_searches_clear_history_message')),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: Text(languageProvider.translate('cancel')),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: Text(languageProvider.translate('clear')),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await _searchTagsService.clearSearchHistory();
                            }
                          },
                          child: Text(languageProvider.translate('clear')),
                        ),
                      ],
                    ),
                  ),
                  ...searchHistory.map((query) => ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(
                          query,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.bookmark_add_outlined),
                              onPressed: () async {
                                await _searchTagsService.addSavedSearch(query, query);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(languageProvider.translate('saved_searches_added_to_saved')),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                              tooltip: languageProvider.translate('saved_searches_save_this'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () async {
                                await _searchTagsService.removeFromSearchHistory(query);
                              },
                              tooltip: languageProvider.translate('delete'),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onSearchSelected(query);
                        },
                      )),
                ],

                // Empty state
                if (savedSearches.isEmpty && searchHistory.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bookmark_border,
                            size: 64,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            languageProvider.translate('saved_searches_empty'),
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _showAddDialog,
                            icon: const Icon(Icons.add),
                            label: Text(languageProvider.translate('saved_searches_add')),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
