import 'package:flutter/material.dart';
import '../../main.dart';

class HelpView extends StatelessWidget {
  const HelpView({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> helpSections = [
      {
        'title': languageProvider.translate('help_search_title'),
        'icon': Icons.search,
        'items': [
          languageProvider.translate('help_search_1'),
          languageProvider.translate('help_search_2'),
          languageProvider.translate('help_search_3'),
          languageProvider.translate('help_search_4'),
        ],
      },
      {
        'title': languageProvider.translate('help_navigation_title'),
        'icon': Icons.navigation,
        'items': [
          languageProvider.translate('help_navigation_1'),
          languageProvider.translate('help_navigation_2'),
          languageProvider.translate('help_navigation_3'),
        ],
      },
      {
        'title': languageProvider.translate('help_account_title'),
        'icon': Icons.account_circle,
        'items': [
          languageProvider.translate('help_account_1'),
          languageProvider.translate('help_account_2'),
          languageProvider.translate('help_account_3'),
        ],
      },
      {
        'title': languageProvider.translate('help_downloads_title'),
        'icon': Icons.download,
        'items': [
          languageProvider.translate('help_downloads_1'),
          languageProvider.translate('help_downloads_2'),
        ],
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('help')),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: helpSections.length,
        itemBuilder: (context, index) {
          final section = helpSections[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: ExpansionTile(
              leading: Icon(section['icon'] as IconData),
              title: Text(
                section['title'] as String,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              children: (section['items'] as List<String>).map((item) {
                return ListTile(
                  leading: const Icon(Icons.arrow_right, size: 20),
                  title: Text(item, style: const TextStyle(fontSize: 14)),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}
