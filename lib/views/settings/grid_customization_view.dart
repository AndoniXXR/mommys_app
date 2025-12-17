import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/grid_customization_service.dart';
import '../../main.dart' show gridCustomizationService, languageProvider;

class GridCustomizationView extends StatefulWidget {
  const GridCustomizationView({super.key});

  @override
  State<GridCustomizationView> createState() => _GridCustomizationViewState();
}

class _GridCustomizationViewState extends State<GridCustomizationView> {
  @override
  void initState() {
    super.initState();
    gridCustomizationService.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    gridCustomizationService.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  String _t(String key) => languageProvider.translate(key);

  Future<void> _showNumberInputDialog({
    required String title,
    required int currentValue,
    required int min,
    required int max,
    required Function(int) onSave,
  }) async {
    final controller = TextEditingController(text: currentValue.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: InputDecoration(
            hintText: '$min - $max',
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_t('cancel')),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text) ?? currentValue;
              Navigator.pop(context, value.clamp(min, max));
            },
            child: Text(_t('save')),
          ),
        ],
      ),
    );

    if (result != null) {
      onSave(result);
    }
  }

  void _clearViewedPosts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('grid_clear_viewed_title')),
        content: Text(_t('grid_clear_viewed_message').replaceAll('{0}', gridCustomizationService.viewedPostsCount.toString())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_t('cancel')),
          ),
          TextButton(
            onPressed: () {
              gridCustomizationService.clearViewedPosts();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(_t('grid_viewed_cleared'))),
              );
            },
            child: Text(_t('grid_clear')),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderWithInput({
    required String title,
    required String subtitle,
    required int value,
    required int min,
    required int max,
    required Function(int) onChanged,
  }) {
    return ListTile(
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: value.toDouble(),
                  min: min.toDouble(),
                  max: max.toDouble(),
                  divisions: max - min,
                  onChanged: (v) => onChanged(v.toInt()),
                ),
              ),
              GestureDetector(
                onTap: () => _showNumberInputDialog(
                  title: title,
                  currentValue: value,
                  min: min,
                  max: max,
                  onSave: onChanged,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    value.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      isThreeLine: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('grid_title')),
      ),
      body: ListView(
        children: [
          // Statistics
          SwitchListTile(
            title: Text(_t('grid_statistics')),
            subtitle: Text(_t('grid_statistics_desc')),
            value: gridCustomizationService.showStatistics,
            onChanged: (value) => gridCustomizationService.setShowStatistics(value),
          ),

          // Info Button
          SwitchListTile(
            title: Text(_t('grid_info_button')),
            subtitle: Text(_t('grid_info_button_desc')),
            value: gridCustomizationService.showInfoButton,
            onChanged: (value) => gridCustomizationService.setShowInfoButton(value),
          ),

          // New Post Icon
          SwitchListTile(
            title: Text(_t('grid_new_post_icon')),
            subtitle: Text(_t('grid_new_post_icon_desc')),
            value: gridCustomizationService.showNewPostIcon,
            onChanged: (value) => gridCustomizationService.setShowNewPostIcon(value),
          ),

          // Darken Viewed Posts
          SwitchListTile(
            title: Text(_t('grid_darken_viewed')),
            subtitle: Text(_t('grid_darken_viewed_desc')),
            value: gridCustomizationService.darkenViewedPosts,
            onChanged: (value) => gridCustomizationService.setDarkenViewedPosts(value),
          ),

          const Divider(),

          // Hide Viewed Posts
          SwitchListTile(
            title: Text(_t('grid_hide_viewed')),
            subtitle: Text(_t('grid_hide_viewed_desc')),
            value: gridCustomizationService.hideViewedPosts,
            onChanged: (value) => gridCustomizationService.setHideViewedPosts(value),
          ),

          // Clear Viewed Posts
          ListTile(
            title: Text(_t('grid_clear_viewed')),
            subtitle: Text(_t('grid_clear_viewed_desc').replaceAll('{0}', gridCustomizationService.viewedPostsCount.toString())),
            trailing: ElevatedButton.icon(
              onPressed: gridCustomizationService.viewedPostsCount > 0 ? _clearViewedPosts : null,
              icon: const Icon(Icons.delete_outline),
              label: Text(gridCustomizationService.viewedPostsCount.toString()),
            ),
            onTap: gridCustomizationService.viewedPostsCount > 0 ? _clearViewedPosts : null,
          ),

          const Divider(),

          // Status Colors
          SwitchListTile(
            title: Text(_t('grid_status_colors')),
            subtitle: Text(_t('grid_status_colors_desc')),
            value: gridCustomizationService.showStatusColors,
            onChanged: (value) => gridCustomizationService.setShowStatusColors(value),
          ),

          // Pull to Refresh
          SwitchListTile(
            title: Text(_t('grid_pull_to_refresh')),
            subtitle: Text(_t('grid_pull_to_refresh_desc')),
            value: gridCustomizationService.enablePullToRefresh,
            onChanged: (value) => gridCustomizationService.setEnablePullToRefresh(value),
          ),

          const Divider(),

          // Post Height
          _buildSliderWithInput(
            title: _t('grid_post_height'),
            subtitle: _t('grid_post_height_desc'),
            value: gridCustomizationService.postHeightPercent,
            min: 1,
            max: 200,
            onChanged: (value) => gridCustomizationService.setPostHeightPercent(value),
          ),

          // Posts per Row
          _buildSliderWithInput(
            title: _t('grid_posts_per_row'),
            subtitle: _t('grid_posts_per_row_desc'),
            value: gridCustomizationService.postsPerRow,
            min: 1,
            max: 9,
            onChanged: (value) => gridCustomizationService.setPostsPerRow(value),
          ),

          // Posts per Page
          _buildSliderWithInput(
            title: _t('grid_posts_per_page'),
            subtitle: _t('grid_posts_per_page_desc'),
            value: gridCustomizationService.postsPerPage,
            min: 1,
            max: 320,
            onChanged: (value) => gridCustomizationService.setPostsPerPage(value),
          ),

          const Divider(),

          // Play GIFs
          SwitchListTile(
            title: Text(_t('grid_play_gifs')),
            subtitle: Text(_t('grid_play_gifs_desc')),
            value: gridCustomizationService.playGifs,
            onChanged: (value) => gridCustomizationService.setPlayGifs(value),
          ),

          // Next/Prev Buttons
          SwitchListTile(
            title: Text(_t('grid_next_prev_buttons')),
            subtitle: Text(_t('grid_next_prev_buttons_desc')),
            value: gridCustomizationService.showNextPrevButtons,
            onChanged: (value) => gridCustomizationService.setShowNextPrevButtons(value),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
