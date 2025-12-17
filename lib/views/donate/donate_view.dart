import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../main.dart';

class DonateView extends StatelessWidget {
  const DonateView({super.key});

  // Lista de donadores (puede conectarse a un backend en el futuro)
  final List<Map<String, String>> donors = const [
    // {'name': 'Usuario1', 'amount': '\$10', 'date': '2025-12'},
    // {'name': 'Usuario2', 'amount': '\$5', 'date': '2025-11'},
  ];

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('donate')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Header with heart icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite,
                size: 50,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              languageProvider.translate('donate_title'),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              languageProvider.translate('donate_description'),
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            // Donation buttons
            _buildDonationButton(
              context,
              icon: Icons.payment,
              label: 'PayPal',
              color: const Color(0xFF003087),
              onTap: () => _openUrl('https://paypal.me/loona621'),
            ),
            const SizedBox(height: 12),
            _buildDonationButton(
              context,
              icon: Icons.star,
              label: 'Patreon',
              color: const Color(0xFFFF424D),
              onTap: () => _openUrl('https://patreon.com/loona621'),
            ),
            const SizedBox(height: 12),
            _buildDonationButton(
              context,
              icon: Icons.coffee,
              label: 'Ko-fi',
              color: const Color(0xFFFF5E5B),
              onTap: () => _openUrl('https://ko-fi.com/loona621'),
            ),
            const SizedBox(height: 32),
            // What donations support
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline),
                        const SizedBox(width: 12),
                        Text(
                          languageProvider.translate('donate_supports'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildSupportItem(Icons.update, languageProvider.translate('donate_support_1')),
                    _buildSupportItem(Icons.bug_report, languageProvider.translate('donate_support_2')),
                    _buildSupportItem(Icons.new_releases, languageProvider.translate('donate_support_3')),
                    _buildSupportItem(Icons.cloud, languageProvider.translate('donate_support_4')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Donors section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.people),
                        const SizedBox(width: 12),
                        Text(
                          languageProvider.translate('donors_list'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(),
                    if (donors.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.volunteer_activism, size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                languageProvider.translate('no_donors_yet'),
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                languageProvider.translate('be_first_donor'),
                                style: TextStyle(color: Colors.grey[500], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...donors.map((donor) => ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.red.withValues(alpha: 0.1),
                              child: const Icon(Icons.favorite, color: Colors.red, size: 20),
                            ),
                            title: Text(donor['name'] ?? ''),
                            subtitle: Text(donor['date'] ?? ''),
                            trailing: Text(
                              donor['amount'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                            ),
                          )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              languageProvider.translate('donate_thanks'),
              style: TextStyle(color: Colors.grey[500], fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDonationButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white),
        label: Text(
          '${languageProvider.translate('donate_with')} $label',
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildSupportItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.green),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
