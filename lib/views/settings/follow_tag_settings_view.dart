import 'package:flutter/material.dart';
import '../../main.dart';
import '../../services/tag_follow_service.dart';

class FollowTagSettingsView extends StatefulWidget {
  const FollowTagSettingsView({super.key});

  @override
  State<FollowTagSettingsView> createState() => _FollowTagSettingsViewState();
}

class _FollowTagSettingsViewState extends State<FollowTagSettingsView> {
  final TagFollowService _tagFollowService = TagFollowService();

  @override
  void initState() {
    super.initState();
    _tagFollowService.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([languageProvider, themeProvider, _tagFollowService]),
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(languageProvider.translate('follow_tag')),
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          ),
          body: ListView(
            children: [
              _buildSwitchItem(
                Icons.notifications_active,
                languageProvider.translate('enable_tag_following'),
                _tagFollowService.tagFollowingEnabled,
                (v) async {
                  await _tagFollowService.setTagFollowingEnabled(v);
                },
              ),
              
              _buildActionItem(
                Icons.label,
                languageProvider.translate('manage_followed_tags'),
                onTap: _tagFollowService.tagFollowingEnabled ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ManageFollowedTagsView()),
                  );
                } : null,
              ),
              
              _buildSwitchItem(
                Icons.wifi,
                languageProvider.translate('unmetered_network_only'),
                _tagFollowService.unmeteredNetworkOnly,
                _tagFollowService.tagFollowingEnabled 
                    ? (v) async {
                        await _tagFollowService.setUnmeteredNetworkOnly(v);
                      }
                    : null,
              ),
              
              _buildActionItem(
                Icons.schedule,
                languageProvider.translate('check_interval'),
                subtitle: _tagFollowService.getIntervalDisplayString(),
                onTap: _tagFollowService.tagFollowingEnabled ? () {
                  _showIntervalDialog();
                } : null,
              ),
              
              _buildSwitchItem(
                Icons.label_outline,
                languageProvider.translate('show_tags_in_notification'),
                _tagFollowService.showTagsInNotification,
                _tagFollowService.tagFollowingEnabled 
                    ? (v) async {
                        await _tagFollowService.setShowTagsInNotification(v);
                      }
                    : null,
              ),
              
              _buildSwitchItem(
                Icons.bookmark,
                languageProvider.translate('indicate_in_saved_searches'),
                _tagFollowService.indicateInSavedSearches,
                _tagFollowService.tagFollowingEnabled 
                    ? (v) async {
                        await _tagFollowService.setIndicateInSavedSearches(v);
                      }
                    : null,
              ),
              
              _buildActionItem(
                Icons.bug_report,
                languageProvider.translate('view_app_logs'),
                onTap: () {
                  _showLogsDialog();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showIntervalDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(languageProvider.translate('check_interval')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIntervalOption(5, '5 minutos'),
              _buildIntervalOption(10, '10 minutos'),
              _buildIntervalOption(30, '30 minutos'),
              _buildIntervalOption(60, '1 hora'),
              _buildIntervalOption(120, '2 horas'),
              ListTile(
                leading: Radio<int>(
                  value: -1,
                  groupValue: _tagFollowService.checkIntervalMinutes,
                  onChanged: (_) => _showCustomIntervalDialog(),
                ),
                title: Text(languageProvider.translate('custom')),
                onTap: _showCustomIntervalDialog,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(languageProvider.translate('cancel')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildIntervalOption(int minutes, String label) {
    return ListTile(
      leading: Radio<int>(
        value: minutes,
        groupValue: _tagFollowService.checkIntervalMinutes,
        activeColor: Theme.of(context).colorScheme.primary,
        onChanged: (v) async {
          await _tagFollowService.setCheckIntervalMinutes(v!);
          Navigator.pop(context);
        },
      ),
      title: Text(label),
      onTap: () async {
        await _tagFollowService.setCheckIntervalMinutes(minutes);
        Navigator.pop(context);
      },
    );
  }

  void _showCustomIntervalDialog() {
    Navigator.pop(context); // Close first dialog
    
    final controller = TextEditingController();
    String unit = 'minutes'; // minutes or hours
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(languageProvider.translate('custom_interval')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: languageProvider.translate('time_value'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: Text(languageProvider.translate('minutes')),
                          value: 'minutes',
                          groupValue: unit,
                          onChanged: (v) => setDialogState(() => unit = v!),
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: Text(languageProvider.translate('hours')),
                          value: 'hours',
                          groupValue: unit,
                          onChanged: (v) => setDialogState(() => unit = v!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(languageProvider.translate('cancel')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final value = int.tryParse(controller.text);
                    if (value != null && value > 0) {
                      int minutes = unit == 'hours' ? value * 60 : value;
                      // Minimum 1 minute, maximum 24 hours
                      minutes = minutes.clamp(1, 1440);
                      await _tagFollowService.setCheckIntervalMinutes(minutes);
                      Navigator.pop(context);
                    }
                  },
                  child: Text(languageProvider.translate('save')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showLogsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(languageProvider.translate('view_app_logs')),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView(
              children: [
                Text(
                  'Logs de la aplicación',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '[${DateTime.now().toString().substring(0, 19)}] App iniciada\n'
                    '[${DateTime.now().toString().substring(0, 19)}] Tag follow service inicializado\n'
                    '[${DateTime.now().toString().substring(0, 19)}] Tags seguidos: ${_tagFollowService.followedTags.length}\n'
                    '[${DateTime.now().toString().substring(0, 19)}] Intervalo: ${_tagFollowService.checkIntervalMinutes} min',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(languageProvider.translate('close')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSwitchItem(IconData icon, String title, bool value, Function(bool)? onChanged) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEnabled = onChanged != null;
    return SwitchListTile(
      secondary: Icon(icon, color: isEnabled ? colorScheme.onSurface.withOpacity(0.7) : colorScheme.onSurface.withOpacity(0.3)),
      title: Text(title, style: TextStyle(color: isEnabled ? colorScheme.onSurface : colorScheme.onSurface.withOpacity(0.5))),
      value: value,
      onChanged: onChanged,
      activeColor: Colors.blue,
      inactiveTrackColor: colorScheme.onSurface.withOpacity(0.1),
    );
  }

  Widget _buildActionItem(IconData icon, String title, {VoidCallback? onTap, String? subtitle}) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEnabled = onTap != null;
    return ListTile(
      leading: Icon(icon, color: isEnabled ? colorScheme.onSurface.withOpacity(0.7) : colorScheme.onSurface.withOpacity(0.3)),
      title: Text(title, style: TextStyle(color: isEnabled ? colorScheme.onSurface : colorScheme.onSurface.withOpacity(0.5))),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6), fontSize: 12)) : null,
      trailing: Icon(Icons.chevron_right, color: isEnabled ? colorScheme.onSurface.withOpacity(0.3) : colorScheme.onSurface.withOpacity(0.1)),
      onTap: onTap,
      enabled: isEnabled,
    );
  }
}

/// View to manage followed tags
class ManageFollowedTagsView extends StatefulWidget {
  const ManageFollowedTagsView({super.key});

  @override
  State<ManageFollowedTagsView> createState() => _ManageFollowedTagsViewState();
}

class _ManageFollowedTagsViewState extends State<ManageFollowedTagsView> {
  final TagFollowService _tagFollowService = TagFollowService();
  final TextEditingController _tagController = TextEditingController();

  @override
  void dispose() {
    _tagController.dispose();
    super.dispose();
  }

  void _addTag() async {
    final tag = _tagController.text.trim();
    if (tag.isNotEmpty) {
      await _tagFollowService.addFollowedTag(tag);
      _tagController.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return ListenableBuilder(
      listenable: _tagFollowService,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(languageProvider.translate('manage_followed_tags')),
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          ),
          body: Column(
            children: [
              // Add tag input
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tagController,
                        decoration: InputDecoration(
                          hintText: languageProvider.translate('enter_tag'),
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.label),
                        ),
                        onSubmitted: (_) => _addTag(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filled(
                      onPressed: _addTag,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              
              // Tags list
              Expanded(
                child: _tagFollowService.followedTags.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.label_off,
                              size: 64,
                              color: colorScheme.onSurface.withOpacity(0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              languageProvider.translate('no_followed_tags'),
                              style: TextStyle(
                                color: colorScheme.onSurface.withOpacity(0.5),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _tagFollowService.followedTags.length,
                        itemBuilder: (context, index) {
                          final tag = _tagFollowService.followedTags[index];
                          return ListTile(
                            leading: const Icon(Icons.label),
                            title: Text(tag.tag),
                            subtitle: Text(
                              'Añadido: ${tag.addedAt.toString().substring(0, 10)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              color: Colors.red,
                              onPressed: () async {
                                await _tagFollowService.removeFollowedTag(tag.tag);
                                setState(() {});
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
