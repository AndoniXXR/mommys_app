import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../main.dart';

class AboutAppView extends StatelessWidget {
  const AboutAppView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('about')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Logo
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.pets,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            // App name
            const Text(
              'App621',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              languageProvider.translate('about_description'),
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // Version
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${languageProvider.translate('version')}: 1.0.0',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 32),
            // Developers section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.code),
                        const SizedBox(width: 12),
                        Text(
                          languageProvider.translate('developers'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(),
                    ListTile(
                      leading: const CircleAvatar(child: Text('L')),
                      title: const Text('Loona'),
                      subtitle: Text(languageProvider.translate('lead_developer')),
                      trailing: IconButton(
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => launchUrl(Uri.parse('https://e621.net/users/Loona')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Terms and Privacy
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.description),
                    title: Text(languageProvider.translate('terms_of_service')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showTermsDialog(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip),
                    title: Text(languageProvider.translate('privacy_policy')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showPrivacyDialog(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Links
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.web),
                    title: const Text('e621.net'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => launchUrl(Uri.parse('https://e621.net')),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.child_care),
                    title: const Text('e926.net'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => launchUrl(Uri.parse('https://e926.net')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text(
              '© 2025 App621. ${languageProvider.translate('all_rights_reserved')}',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showTermsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('terms_of_service')),
        content: SingleChildScrollView(
          child: Text(languageProvider.translate('terms_content')),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('ok')),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('privacy_policy')),
        content: SingleChildScrollView(
          child: Text(languageProvider.translate('privacy_content')),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('ok')),
          ),
        ],
      ),
    );
  }
}
