import 'package:flutter/material.dart';
import 'settings/general_settings_view.dart';
import 'settings/follow_tag_settings_view.dart';
import 'settings/search_tags_settings_view.dart';
import 'settings/grid_customization_view.dart';
import 'settings/post_customization_view.dart';
import 'settings/storage_settings_view.dart';
import 'settings/cloudflare_webview.dart';
import 'settings/ads_settings_view.dart';
import 'settings/crash_reports_view.dart';
import 'settings/analytics_settings_view.dart';
import 'settings/proxy_settings_view.dart';
import 'login_view.dart';
import '../services/backup_service.dart';
import '../main.dart'; // Access languageProvider

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  Future<void> _showExportDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('export_app_data')),
        content: Text(languageProvider.translate('export_confirm_message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(languageProvider.translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(languageProvider.translate('export')),
          ),
        ],
      ),
    );
    
    if (confirmed != true || !context.mounted) return;
    
    final backupService = BackupService();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Text(languageProvider.translate('export_in_progress')),
          ],
        ),
      ),
    );
    
    final success = await backupService.exportToFile(context);
    
    if (context.mounted) {
      Navigator.pop(context); // Close loading dialog
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success 
              ? languageProvider.translate('export_success')
              : languageProvider.translate('export_failed'),
          ),
        ),
      );
    }
  }

  Future<void> _showImportDialog(BuildContext context) async {
    // Show confirmation dialog first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('import_app_data')),
        content: Text(languageProvider.translate('import_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(languageProvider.translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(languageProvider.translate('import')),
          ),
        ],
      ),
    );
    
    if (confirmed != true || !context.mounted) return;
    
    final backupService = BackupService();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Text(languageProvider.translate('import_in_progress')),
          ],
        ),
      ),
    );
    
    final success = await backupService.importFromFile();
    
    if (context.mounted) {
      Navigator.pop(context); // Close loading dialog
      
      if (success) {
        // Show success and prompt restart
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text(languageProvider.translate('import_success')),
            content: Text(languageProvider.translate('import_restart_required')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(languageProvider.translate('ok')),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(languageProvider.translate('import_failed'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageProvider,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(languageProvider.translate('settings_title')),
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
          ),
          body: ListView(
            children: [
              _buildSectionHeader(languageProvider.translate('account')),
              _buildSettingItem(context, Icons.login, languageProvider.translate('login'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginView()),
                );
              }),

              _buildSectionHeader(languageProvider.translate('general')),
              _buildSettingItem(context, Icons.settings, languageProvider.translate('general'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GeneralSettingsView()),
                );
              }),
              _buildSettingItem(context, Icons.tag, languageProvider.translate('follow_tag'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FollowTagSettingsView()),
                );
              }),
              _buildSettingItem(context, Icons.search, languageProvider.translate('search_and_tags'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SearchTagsSettingsView()),
                );
              }),
              _buildSettingItem(context, Icons.grid_view, languageProvider.translate('grid_customization'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GridCustomizationView()),
                );
              }),
              _buildSettingItem(context, Icons.view_agenda, languageProvider.translate('post_customization'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PostCustomizationView()),
                );
              }),
              _buildSettingItem(context, Icons.storage, languageProvider.translate('storage_and_downloads'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const StorageSettingsView()),
                );
              }),

              _buildSectionHeader(languageProvider.translate('export_import')),
              _buildSettingItem(context, Icons.upload, languageProvider.translate('export_app_data'), onTap: () {
                _showExportDialog(context);
              }),
              _buildSettingItem(context, Icons.download, languageProvider.translate('import_app_data'), onTap: () {
                _showImportDialog(context);
              }),

              _buildSectionHeader(languageProvider.translate('cookies_cloudflare')),
              _buildSettingItem(context, Icons.refresh, languageProvider.translate('reload_cookies'), onTap: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (context) => const CloudflareWebView()),
                );
                
                if (result == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(languageProvider.translate('cookies_updated'))),
                  );
                }
              }),

              _buildSectionHeader(languageProvider.translate('optional_ads')),
              _buildSettingItem(context, Icons.ad_units, languageProvider.translate('optional_ads'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdsSettingsView()),
                );
              }),

              _buildSectionHeader(languageProvider.translate('privacy')),
              _buildSettingItem(context, Icons.bug_report, languageProvider.translate('send_crash_reports'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CrashReportsView()),
                );
              }),
              _buildSettingItem(context, Icons.analytics, languageProvider.translate('send_analytics'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AnalyticsSettingsView()),
                );
              }),

              _buildSectionHeader(languageProvider.translate('network')),
              _buildSettingItem(context, Icons.router, languageProvider.translate('proxy_settings'), onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProxySettingsView()),
                );
              }),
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

  Widget _buildSettingItem(BuildContext context, IconData icon, String title, {VoidCallback? onTap}) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: colorScheme.onSurface.withOpacity(0.7)),
      title: Text(title, style: TextStyle(color: colorScheme.onSurface)),
      trailing: Icon(Icons.chevron_right, color: colorScheme.onSurface.withOpacity(0.3)),
      onTap: onTap ?? () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title: ${languageProvider.translate('coming_soon')}')),
        );
      },
    );
  }
}

