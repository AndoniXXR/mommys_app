import 'package:flutter/material.dart';
import '../../main.dart';

class LicensesView extends StatelessWidget {
  const LicensesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('licenses')),
      ),
      body: ListView(
        children: [
          // App license
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.pets, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      const Text(
                        'App621',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'MIT License\n\n'
                    'Copyright (c) 2025 Loona\n\n'
                    'Permission is hereby granted, free of charge, to any person obtaining a copy '
                    'of this software and associated documentation files (the "Software"), to deal '
                    'in the Software without restriction, including without limitation the rights '
                    'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell '
                    'copies of the Software, and to permit persons to whom the Software is '
                    'furnished to do so, subject to the following conditions:\n\n'
                    'The above copyright notice and this permission notice shall be included in all '
                    'copies or substantial portions of the Software.\n\n'
                    'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR '
                    'IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, '
                    'FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          // Third party licenses button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.library_books),
                title: Text(languageProvider.translate('third_party_licenses')),
                subtitle: Text(languageProvider.translate('view_all_licenses')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  showLicensePage(
                    context: context,
                    applicationName: 'App621',
                    applicationVersion: '1.0.0',
                    applicationIcon: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Icon(
                        Icons.pets,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Main dependencies
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              languageProvider.translate('main_dependencies'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          const SizedBox(height: 8),
          _buildDependencyTile('Flutter', 'BSD-3-Clause', 'https://flutter.dev'),
          _buildDependencyTile('provider', 'MIT', 'State management'),
          _buildDependencyTile('http', 'BSD-3-Clause', 'HTTP client'),
          _buildDependencyTile('shared_preferences', 'BSD-3-Clause', 'Local storage'),
          _buildDependencyTile('cached_network_image', 'MIT', 'Image caching'),
          _buildDependencyTile('video_player', 'BSD-3-Clause', 'Video playback'),
          _buildDependencyTile('url_launcher', 'BSD-3-Clause', 'URL handling'),
          _buildDependencyTile('flutter_downloader', 'BSD-3-Clause', 'File downloads'),
          _buildDependencyTile('local_auth', 'BSD-3-Clause', 'Biometric authentication'),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildDependencyTile(String name, String license, String description) {
    return ListTile(
      leading: const Icon(Icons.extension, size: 20),
      title: Text(name),
      subtitle: Text(description),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(license, style: const TextStyle(fontSize: 11)),
      ),
    );
  }
}
