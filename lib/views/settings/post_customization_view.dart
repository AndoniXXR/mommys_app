import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/post_view_service.dart';
import '../../main.dart' show postViewService, languageProvider;

class PostCustomizationView extends StatefulWidget {
  const PostCustomizationView({super.key});

  @override
  State<PostCustomizationView> createState() => _PostCustomizationViewState();
}

class _PostCustomizationViewState extends State<PostCustomizationView> {
  String? _username;

  @override
  void initState() {
    super.initState();
    postViewService.addListener(_onServiceChanged);
    _loadUser();
  }

  @override
  void dispose() {
    postViewService.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _username = prefs.getString('username');
    });
  }

  String _t(String key) => languageProvider.translate(key);

  void _showVideoQualityMenu() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('postview_video_quality')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRadioOption('original', _t('postview_quality_original'), postViewService.defaultVideoQuality, (value) {
              postViewService.setDefaultVideoQuality(value);
              Navigator.pop(context);
            }),
            _buildRadioOption('720p', '720p', postViewService.defaultVideoQuality, (value) {
              postViewService.setDefaultVideoQuality(value);
              Navigator.pop(context);
            }),
            _buildRadioOption('480p', '480p', postViewService.defaultVideoQuality, (value) {
              postViewService.setDefaultVideoQuality(value);
              Navigator.pop(context);
            }),
          ],
        ),
      ),
    );
  }

  void _showVideoFormatMenu() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('postview_video_format')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRadioOption('mp4', 'MP4', postViewService.defaultVideoFormat, (value) {
              postViewService.setDefaultVideoFormat(value);
              Navigator.pop(context);
            }),
            _buildRadioOption('webm', 'WebM', postViewService.defaultVideoFormat, (value) {
              postViewService.setDefaultVideoFormat(value);
              Navigator.pop(context);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioOption(String value, String label, String groupValue, Function(String) onChanged) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
      groupValue: groupValue,
      onChanged: (v) => onChanged(v!),
    );
  }

  void _showLoginRequiredMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_t('login_required_function'))),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('postview_title')),
      ),
      body: ListView(
        children: [
          // --- Display Section ---
          _buildSectionHeader(_t('postview_display')),

          SwitchListTile(
            title: Text(_t('postview_expand_tags')),
            subtitle: Text(_t('postview_expand_tags_desc')),
            value: postViewService.alwaysExpandTags,
            onChanged: (value) => postViewService.setAlwaysExpandTags(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_expand_description')),
            subtitle: Text(_t('postview_expand_description_desc')),
            value: postViewService.alwaysExpandDescription,
            onChanged: (value) => postViewService.setAlwaysExpandDescription(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_back_button')),
            subtitle: Text(_t('postview_back_button_desc')),
            value: postViewService.showBackButton,
            onChanged: (value) => postViewService.setShowBackButton(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_high_res')),
            subtitle: Text(_t('postview_high_res_desc')),
            value: postViewService.loadHighResImages,
            onChanged: (value) => postViewService.setLoadHighResImages(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_edge_navigation')),
            subtitle: Text(_t('postview_edge_navigation_desc')),
            value: postViewService.edgeNavigation,
            onChanged: (value) => postViewService.setEdgeNavigation(value),
          ),

          const Divider(),

          // --- Screen Section ---
          _buildSectionHeader(_t('postview_screen')),

          SwitchListTile(
            title: Text(_t('postview_keep_screen_on')),
            subtitle: Text(_t('postview_keep_screen_on_desc')),
            value: postViewService.keepScreenOn,
            onChanged: (value) => postViewService.setKeepScreenOn(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_hide_status_bar')),
            subtitle: Text(_t('postview_hide_status_bar_desc')),
            value: postViewService.hideStatusBar,
            onChanged: (value) => postViewService.setHideStatusBar(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_hide_nav_bar')),
            subtitle: Text(_t('postview_hide_nav_bar_desc')),
            value: postViewService.hideNavigationBar,
            onChanged: (value) => postViewService.setHideNavigationBar(value),
          ),

          const Divider(),

          // --- Video Section ---
          _buildSectionHeader(_t('postview_video')),

          ListTile(
            title: Text(_t('postview_video_quality')),
            subtitle: Text(_t('postview_video_quality_desc')),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                postViewService.defaultVideoQuality == 'original' 
                    ? _t('postview_quality_original') 
                    : postViewService.defaultVideoQuality,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            onTap: _showVideoQualityMenu,
          ),

          ListTile(
            title: Text(_t('postview_video_format')),
            subtitle: Text(_t('postview_video_format_desc')),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                postViewService.defaultVideoFormat.toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            onTap: _showVideoFormatMenu,
          ),

          SwitchListTile(
            title: Text(_t('postview_mute_videos')),
            subtitle: Text(_t('postview_mute_videos_desc')),
            value: postViewService.muteVideos,
            onChanged: (value) => postViewService.setMuteVideos(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_landscape_fullscreen')),
            subtitle: Text(_t('postview_landscape_fullscreen_desc')),
            value: postViewService.landscapeFullscreenVideos,
            onChanged: (value) => postViewService.setLandscapeFullscreenVideos(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_fullscreen_videos')),
            subtitle: Text(_t('postview_fullscreen_videos_desc')),
            value: postViewService.fullscreenVideos,
            onChanged: (value) => postViewService.setFullscreenVideos(value),
          ),

          const Divider(),

          // --- Actions Section ---
          _buildSectionHeader(_t('postview_actions')),

          SwitchListTile(
            title: Text(_t('postview_vote_on_favorite')),
            subtitle: Text(_username == null 
                ? _t('postview_login_required') 
                : _t('postview_vote_on_favorite_desc')),
            value: postViewService.voteOnFavorite,
            onChanged: _username != null 
                ? (value) => postViewService.setVoteOnFavorite(value)
                : (value) => _showLoginRequiredMessage(),
          ),

          SwitchListTile(
            title: Text(_t('postview_vote_on_download')),
            subtitle: Text(_username == null 
                ? _t('postview_login_required') 
                : _t('postview_vote_on_download_desc')),
            value: postViewService.voteOnDownload,
            onChanged: _username != null 
                ? (value) => postViewService.setVoteOnDownload(value)
                : (value) => _showLoginRequiredMessage(),
          ),

          SwitchListTile(
            title: Text(_t('postview_favorite_on_download')),
            subtitle: Text(_username == null 
                ? _t('postview_login_required') 
                : _t('postview_favorite_on_download_desc')),
            value: postViewService.favoriteOnDownload,
            onChanged: _username != null 
                ? (value) => postViewService.setFavoriteOnDownload(value)
                : (value) => _showLoginRequiredMessage(),
          ),

          SwitchListTile(
            title: Text(_t('postview_hold_to_unfavorite')),
            subtitle: Text(_t('postview_hold_to_unfavorite_desc')),
            value: postViewService.holdToUnfavorite,
            onChanged: (value) => postViewService.setHoldToUnfavorite(value),
          ),

          const Divider(),

          // --- UI Section ---
          _buildSectionHeader(_t('postview_ui')),

          SwitchListTile(
            title: Text(_t('postview_hide_score')),
            subtitle: Text(_t('postview_hide_score_desc')),
            value: postViewService.hidePostScore,
            onChanged: (value) => postViewService.setHidePostScore(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_preview_on_swipe')),
            subtitle: Text(_t('postview_preview_on_swipe_desc')),
            value: postViewService.previewOnSwipe,
            onChanged: (value) => postViewService.setPreviewOnSwipe(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_fullscreen_menu')),
            subtitle: Text(_t('postview_fullscreen_menu_desc')),
            value: postViewService.fullscreenMenuButton,
            onChanged: (value) => postViewService.setFullscreenMenuButton(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_hide_comments')),
            subtitle: Text(_t('postview_hide_comments_desc')),
            value: postViewService.hideCommentsButton,
            onChanged: (value) => postViewService.setHideCommentsButton(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_pull_to_close')),
            subtitle: Text(_t('postview_pull_to_close_desc')),
            value: postViewService.pullToClose,
            onChanged: (value) => postViewService.setPullToClose(value),
          ),

          const Divider(),

          // --- Data Section ---
          _buildSectionHeader(_t('postview_data')),

          SwitchListTile(
            title: Text(_t('postview_data_saver')),
            subtitle: Text(_t('postview_data_saver_desc')),
            value: postViewService.dataSaverMode,
            onChanged: (value) => postViewService.setDataSaverMode(value),
          ),

          SwitchListTile(
            title: Text(_t('postview_disable_share')),
            subtitle: Text(_t('postview_disable_share_desc')),
            value: postViewService.disableShareOptions,
            onChanged: (value) => postViewService.setDisableShareOptions(value),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
