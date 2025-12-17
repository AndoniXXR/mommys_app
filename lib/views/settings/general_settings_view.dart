import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart'; // Access languageProvider, privacyService
import '../../services/localization_service.dart';
import 'blacklist_view.dart';
import '../security/pin_setup_view.dart';

class GeneralSettingsView extends StatefulWidget {
  const GeneralSettingsView({super.key});

  @override
  State<GeneralSettingsView> createState() => _GeneralSettingsViewState();
}

class _GeneralSettingsViewState extends State<GeneralSettingsView> {
  // State variables for switches
  bool _is18Plus = false;
  bool _isBlacklistEnabled = true; // Default true
  bool _blockPostsFromList = false; // Default false
  String _currentHost = 'e926.net';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    if (mounted) {
      setState(() {
        _is18Plus = prefs.getBool('is_18_plus') ?? false;
        _isBlacklistEnabled = prefs.getBool('is_blacklist_enabled') ?? true;
        _blockPostsFromList = prefs.getBool('block_posts_from_list') ?? false;
        final selectedHost = prefs.getString('selected_host') ?? 'https://e621.net';
        _currentHost = _is18Plus 
            ? (selectedHost.contains('e621') ? 'e621.net' : 'e926.net')
            : 'e926.net';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([languageProvider, themeProvider, settingsProvider]),
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(languageProvider.translate('general')),
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          ),
          body: ListView(
            children: [
              _buildSectionHeader(languageProvider.translate('general')),
              _buildActionItem(
                Icons.language, 
                languageProvider.translate('language'),
                onTap: _showLanguageDialog,
              ),
              _buildActionItem(
                Icons.dns, 
                languageProvider.translate('host'),
                subtitle: _currentHost,
                onTap: _showHostSelectionDialog,
              ),
              _buildSwitchItem(Icons.explicit, languageProvider.translate('content_18_plus'), _is18Plus, (v) async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('is_18_plus', v);
                
                // If turning off 18+, force e926. If turning on, default to e621 or last selected
                String newHost = 'e926.net';
                if (v) {
                   final selected = prefs.getString('selected_host') ?? 'https://e621.net';
                   newHost = selected.contains('e621') ? 'e621.net' : 'e926.net';
                }

                setState(() {
                  _is18Plus = v;
                  _currentHost = newHost;
                });
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(v ? languageProvider.translate('host_changed_e621') : languageProvider.translate('host_changed_e926'))),
                  );
                }
              }),
              _buildActionItem(
                Icons.palette, 
                languageProvider.translate('theme'),
                onTap: _showThemeDialog,
              ),
              _buildActionItem(
                Icons.high_quality, 
                'Calidad de los post', 
                subtitle: languageProvider.translate('quality_${settingsProvider.postQuality}'),
                onTap: _showPostQualityDialog,
              ),
              _buildActionItem(
                Icons.photo_size_select_large, 
                'Calidad de miniatura',
                subtitle: languageProvider.translate('quality_${settingsProvider.thumbnailQuality}'),
                onTap: _showThumbnailQualityDialog,
              ),
              
              _buildSectionHeader(languageProvider.translate('blacklist')),
              _buildActionItem(
                Icons.list_alt, 
                'Administrar lista negra',
                onTap: _isBlacklistEnabled ? () async {
                  final prefs = await SharedPreferences.getInstance();
                  final username = prefs.getString('username');
                  if (username == null || username.isEmpty) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(languageProvider.translate('login_required'))),
                      );
                    }
                    return;
                  }
                  if (mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const BlacklistView()),
                    );
                  }
                } : null, // Disable if blacklist is disabled
              ),
              _buildSwitchItem(
                Icons.block, 
                languageProvider.translate('blacklist'), 
                _isBlacklistEnabled, 
                (v) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('is_blacklist_enabled', v);
                  setState(() => _isBlacklistEnabled = v);
                }
              ),
              _buildSwitchItem(
                Icons.playlist_remove, 
                languageProvider.translate('block_list'), 
                _blockPostsFromList, 
                (v) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('block_posts_from_list', v);
                  setState(() => _blockPostsFromList = v);
                }
              ),
              
              _buildSectionHeader(languageProvider.translate('privacy')),
              _buildSwitchItem(
                Icons.visibility_off, 
                languageProvider.translate('hide_in_task_switcher'), 
                privacyService.hideInTaskSwitcher, 
                (v) async {
                  await privacyService.setHideInTaskSwitcher(v);
                  setState(() {});
                }
              ),
              _buildSwitchItem(
                Icons.masks, 
                languageProvider.translate('disguise_app'), 
                privacyService.disguiseApp, 
                (v) async {
                  await privacyService.setDisguiseApp(v);
                  setState(() {});
                }
              ),
              _buildSwitchItem(
                Icons.search, 
                languageProvider.translate('start_in_search'), 
                privacyService.startInSavedSearches, 
                (v) async {
                  await privacyService.setStartInSavedSearches(v);
                  setState(() {});
                }
              ),
              _buildSwitchItem(
                Icons.pin, 
                languageProvider.translate('pin_on_launch'), 
                privacyService.pinOnLaunch, 
                (v) async {
                  if (v) {
                    // Opening PIN setup screen
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PinSetupView(
                          onPinSet: () {
                            setState(() {});
                          },
                        ),
                      ),
                    );
                    if (result == true) {
                      setState(() {});
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(languageProvider.translate('pin_set_successfully'))),
                        );
                      }
                    }
                  } else {
                    // Disable PIN - remove saved PIN
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('app_pin');
                    await privacyService.setPinOnLaunch(false);
                    setState(() {});
                  }
                }
              ),
              _buildSwitchItem(
                Icons.fingerprint, 
                languageProvider.translate('biometrics'), 
                privacyService.enableBiometrics, 
                (v) async {
                  if (v) {
                    // Check if biometrics is available
                    final canUse = await privacyService.canUseBiometrics();
                    if (!canUse) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(languageProvider.translate('biometrics_not_available'))),
                        );
                      }
                      return;
                    }
                    // Try to authenticate to confirm biometrics work
                    final success = await privacyService.authenticateWithBiometrics(
                      reason: 'Confirma tu identidad para activar la biometría',
                    );
                    if (success) {
                      await privacyService.setEnableBiometrics(true);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(languageProvider.translate('biometrics_enabled'))),
                        );
                      }
                    } else {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(languageProvider.translate('biometrics_auth_failed'))),
                        );
                      }
                    }
                  } else {
                    await privacyService.setEnableBiometrics(false);
                  }
                  setState(() {});
                }
              ),
              _buildSwitchItem(
                Icons.lock_clock, 
                languageProvider.translate('instant_auto_lock'), 
                privacyService.instantAutoLock, 
                (v) async {
                  await privacyService.setInstantAutoLock(v);
                  setState(() {});
                }
              ),
              _buildSwitchItem(
                Icons.lock, 
                languageProvider.translate('auto_lock'), 
                privacyService.backgroundAutoLock, 
                (v) async {
                  await privacyService.setBackgroundAutoLock(v);
                  setState(() {});
                }
              ),
            ],
          ),
        );
      },
    );
  }

  void _showHostSelectionDialog() {
    if (!_is18Plus) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.translate('enable_18_plus_to_change_host'))),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(languageProvider.translate('select_host')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('e621.net'),
                leading: Radio<String>(
                  value: 'e621.net',
                  groupValue: _currentHost,
                  activeColor: Theme.of(context).colorScheme.primary,
                  onChanged: (value) => _updateHost('https://e621.net', 'e621.net'),
                ),
                onTap: () => _updateHost('https://e621.net', 'e621.net'),
              ),
              ListTile(
                title: const Text('e926.net'),
                leading: Radio<String>(
                  value: 'e926.net',
                  groupValue: _currentHost,
                  activeColor: Theme.of(context).colorScheme.primary,
                  onChanged: (value) => _updateHost('https://e926.net', 'e926.net'),
                ),
                onTap: () => _updateHost('https://e926.net', 'e926.net'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateHost(String url, String display) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_host', url);
    setState(() {
      _currentHost = display;
    });
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${languageProvider.translate('host_changed_to')} $display')),
      );
    }
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            languageProvider.translate('select_language'),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: LocalizationService().supportedLanguages.length,
              itemBuilder: (context, index) {
                final lang = LocalizationService().supportedLanguages[index];
                final isSelected = lang['code'] == languageProvider.currentLanguage;
                return ListTile(
                  title: Text(
                    '${lang['name']} (${lang['nativeName']})',
                    style: TextStyle(
                      color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  trailing: isSelected ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary) : null,
                  onTap: () {
                    languageProvider.changeLanguage(lang['code']!);
                    Navigator.pop(context);
                  },
                );
              },
            ),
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

  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).dialogBackgroundColor,
          title: Text(languageProvider.translate('select_theme'), style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(languageProvider.translate('theme_dark'), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                leading: Radio<ThemeMode>(
                  value: ThemeMode.dark,
                  groupValue: themeProvider.themeMode,
                  activeColor: Colors.blue,
                  onChanged: (value) {
                    themeProvider.setThemeMode(value!);
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  themeProvider.setThemeMode(ThemeMode.dark);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: Text(languageProvider.translate('theme_light'), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                leading: Radio<ThemeMode>(
                  value: ThemeMode.light,
                  groupValue: themeProvider.themeMode,
                  activeColor: Colors.blue,
                  onChanged: (value) {
                    themeProvider.setThemeMode(value!);
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  themeProvider.setThemeMode(ThemeMode.light);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: Text(languageProvider.translate('theme_system'), style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                leading: Radio<ThemeMode>(
                  value: ThemeMode.system,
                  groupValue: themeProvider.themeMode,
                  activeColor: Colors.blue,
                  onChanged: (value) {
                    themeProvider.setThemeMode(value!);
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  themeProvider.setThemeMode(ThemeMode.system);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPostQualityDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Calidad de los post'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildQualityOption(languageProvider.translate('quality_low'), 'low', settingsProvider.postQuality, settingsProvider.setPostQuality),
              _buildQualityOption(languageProvider.translate('quality_medium'), 'medium', settingsProvider.postQuality, settingsProvider.setPostQuality),
              _buildQualityOption(languageProvider.translate('quality_high'), 'high', settingsProvider.postQuality, settingsProvider.setPostQuality),
            ],
          ),
        );
      },
    );
  }

  void _showThumbnailQualityDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Calidad de miniatura'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildQualityOption(languageProvider.translate('quality_low'), 'low', settingsProvider.thumbnailQuality, settingsProvider.setThumbnailQuality),
              _buildQualityOption(languageProvider.translate('quality_medium'), 'medium', settingsProvider.thumbnailQuality, settingsProvider.setThumbnailQuality),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQualityOption(String title, String value, String groupValue, Function(String) onChanged) {
    return ListTile(
      title: Text(title),
      leading: Radio<String>(
        value: value,
        groupValue: groupValue,
        activeColor: Theme.of(context).colorScheme.primary,
        onChanged: (v) {
          onChanged(v!);
          Navigator.pop(context);
        },
      ),
      onTap: () {
        onChanged(value);
        Navigator.pop(context);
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

  Widget _buildActionItem(IconData icon, String title, {VoidCallback? onTap, String? subtitle}) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEnabled = onTap != null;
    return ListTile(
      leading: Icon(icon, color: isEnabled ? colorScheme.onSurface.withOpacity(0.7) : colorScheme.onSurface.withOpacity(0.3)),
      title: Text(title, style: TextStyle(color: isEnabled ? colorScheme.onSurface : colorScheme.onSurface.withOpacity(0.5))),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6), fontSize: 12)) : null,
      trailing: Icon(Icons.chevron_right, color: isEnabled ? colorScheme.onSurface.withOpacity(0.3) : colorScheme.onSurface.withOpacity(0.1)),
      onTap: onTap ?? () {
        // If onTap is null, it might be disabled intentionally or just not implemented.
        // For "Coming soon" items, we should pass a callback that shows the snackbar.
        // If we pass null, it means disabled.
      },
      enabled: isEnabled,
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
