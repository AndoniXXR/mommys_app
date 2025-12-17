import 'package:flutter/material.dart';
import '../../main.dart';
import '../../services/search_tags_service.dart';

class SearchTagsSettingsView extends StatefulWidget {
  const SearchTagsSettingsView({super.key});

  @override
  State<SearchTagsSettingsView> createState() => _SearchTagsSettingsViewState();
}

class _SearchTagsSettingsViewState extends State<SearchTagsSettingsView> {
  final SearchTagsService _searchTagsService = SearchTagsService();

  @override
  void initState() {
    super.initState();
    _searchTagsService.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([languageProvider, themeProvider, _searchTagsService]),
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(languageProvider.translate('search_and_tags')),
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          ),
          body: ListView(
            children: [
              _buildSectionHeader(languageProvider.translate('search')),
              
              _buildSwitchItem(
                Icons.history,
                languageProvider.translate('search_history'),
                _searchTagsService.searchHistoryEnabled,
                (v) async {
                  await _searchTagsService.setSearchHistoryEnabled(v);
                },
              ),
              
              _buildSwitchItem(
                Icons.auto_awesome,
                languageProvider.translate('search_suggestions'),
                _searchTagsService.searchSuggestionsEnabled,
                (v) async {
                  await _searchTagsService.setSearchSuggestionsEnabled(v);
                },
              ),
              
              _buildSwitchItem(
                Icons.open_in_new,
                languageProvider.translate('continue_search_new_window'),
                _searchTagsService.continueSearchInNewWindow,
                (v) async {
                  await _searchTagsService.setContinueSearchInNewWindow(v);
                },
              ),
              
              _buildSwitchItem(
                Icons.restore,
                languageProvider.translate('last_search_on_open'),
                _searchTagsService.lastSearchOnAppOpen,
                (v) async {
                  await _searchTagsService.setLastSearchOnAppOpen(v);
                },
              ),
              
              _buildSectionHeader(languageProvider.translate('tags')),
              
              _buildSwitchItem(
                Icons.tab,
                languageProvider.translate('open_tags_new_task'),
                _searchTagsService.openTagsInNewTask,
                (v) async {
                  await _searchTagsService.setOpenTagsInNewTask(v);
                },
              ),
              
              _buildSectionHeader(languageProvider.translate('favorites')),
              
              _buildSwitchItem(
                Icons.date_range,
                languageProvider.translate('organize_favorites_by_date'),
                _searchTagsService.organizeFavoritesByDate,
                (v) async {
                  await _searchTagsService.setOrganizeFavoritesByDate(v);
                },
              ),
              
              _buildSectionHeader(languageProvider.translate('results')),
              
              _buildSwitchItem(
                Icons.schedule,
                languageProvider.translate('show_recent_tags_first'),
                _searchTagsService.showRecentTagsFirst,
                (v) async {
                  await _searchTagsService.setShowRecentTagsFirst(v);
                },
              ),
              
              _buildSwitchItem(
                Icons.flash_on,
                languageProvider.translate('include_flash_posts'),
                _searchTagsService.includeFlashPosts,
                (v) async {
                  await _searchTagsService.setIncludeFlashPosts(v);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.blue,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSwitchItem(IconData icon, String title, bool value, Function(bool) onChanged) {
    final colorScheme = Theme.of(context).colorScheme;
    return SwitchListTile(
      secondary: Icon(icon, color: colorScheme.onSurface.withOpacity(0.7)),
      title: Text(title, style: TextStyle(color: colorScheme.onSurface)),
      value: value,
      onChanged: onChanged,
      activeColor: Colors.blue,
      inactiveTrackColor: colorScheme.onSurface.withOpacity(0.1),
    );
  }
}
