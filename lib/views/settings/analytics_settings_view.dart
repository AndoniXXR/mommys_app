import 'package:flutter/material.dart';
import '../../main.dart'; // Access languageProvider, privacyService

class AnalyticsSettingsView extends StatefulWidget {
  const AnalyticsSettingsView({super.key});

  @override
  State<AnalyticsSettingsView> createState() => _AnalyticsSettingsViewState();
}

class _AnalyticsSettingsViewState extends State<AnalyticsSettingsView> {
  @override
  void initState() {
    super.initState();
    privacyService.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    privacyService.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('send_analytics')),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      body: ListView(
        children: [
          // Main toggle
          SwitchListTile(
            title: Text(languageProvider.translate('enable_analytics')),
            subtitle: Text(languageProvider.translate('enable_analytics_desc')),
            value: privacyService.analyticsEnabled,
            onChanged: (value) {
              privacyService.setAnalyticsEnabled(value);
            },
          ),

          const Divider(),

          // Options section (only visible if enabled)
          if (privacyService.analyticsEnabled) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                languageProvider.translate('analytics_options'),
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('share_usage_data')),
              subtitle: Text(languageProvider.translate('share_usage_data_desc')),
              value: privacyService.shareUsageData,
              onChanged: (value) {
                privacyService.setShareUsageData(value);
              },
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('share_search_queries')),
              subtitle: Text(languageProvider.translate('share_search_queries_desc')),
              value: privacyService.shareSearchQueries,
              onChanged: (value) {
                privacyService.setShareSearchQueries(value);
              },
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('share_performance_data')),
              subtitle: Text(languageProvider.translate('share_performance_data_desc')),
              value: privacyService.sharePerformanceData,
              onChanged: (value) {
                privacyService.setSharePerformanceData(value);
              },
            ),

            const Divider(),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                languageProvider.translate('privacy_controls'),
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('anonymize_data')),
              subtitle: Text(languageProvider.translate('anonymize_data_desc')),
              value: privacyService.anonymizeData,
              onChanged: (value) {
                privacyService.setAnonymizeData(value);
              },
            ),
          ],

          // Privacy note
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      languageProvider.translate('analytics_privacy_note'),
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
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
