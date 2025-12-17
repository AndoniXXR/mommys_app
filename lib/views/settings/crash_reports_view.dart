import 'package:flutter/material.dart';
import '../../main.dart'; // Access languageProvider, privacyService

class CrashReportsView extends StatefulWidget {
  const CrashReportsView({super.key});

  @override
  State<CrashReportsView> createState() => _CrashReportsViewState();
}

class _CrashReportsViewState extends State<CrashReportsView> {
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
        title: Text(languageProvider.translate('send_crash_reports')),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      body: ListView(
        children: [
          // Main toggle
          SwitchListTile(
            title: Text(languageProvider.translate('enable_crash_reports')),
            subtitle: Text(languageProvider.translate('enable_crash_reports_desc')),
            value: privacyService.crashReportsEnabled,
            onChanged: (value) {
              privacyService.setCrashReportsEnabled(value);
            },
          ),

          const Divider(),

          // Options section (only visible if enabled)
          if (privacyService.crashReportsEnabled) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                languageProvider.translate('crash_report_options'),
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('include_logs')),
              subtitle: Text(languageProvider.translate('include_logs_desc')),
              value: privacyService.includeLogs,
              onChanged: (value) {
                privacyService.setIncludeLogs(value);
              },
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('include_device_info')),
              subtitle: Text(languageProvider.translate('include_device_info_desc')),
              value: privacyService.includeDeviceInfo,
              onChanged: (value) {
                privacyService.setIncludeDeviceInfo(value);
              },
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('include_screenshots')),
              subtitle: Text(languageProvider.translate('include_screenshots_desc')),
              value: privacyService.includeScreenshots,
              onChanged: (value) {
                privacyService.setIncludeScreenshots(value);
              },
            ),

            SwitchListTile(
              title: Text(languageProvider.translate('auto_send_crash_reports')),
              subtitle: Text(languageProvider.translate('auto_send_crash_reports_desc')),
              value: privacyService.autoSendCrashReports,
              onChanged: (value) {
                privacyService.setAutoSendCrashReports(value);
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
                      languageProvider.translate('crash_reports_privacy_note'),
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
