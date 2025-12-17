import 'package:flutter/material.dart';
import '../../main.dart';

class AdsSettingsView extends StatefulWidget {
  const AdsSettingsView({super.key});

  @override
  State<AdsSettingsView> createState() => _AdsSettingsViewState();
}

class _AdsSettingsViewState extends State<AdsSettingsView> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: adsService,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(languageProvider.translate('optional_ads')),
          ),
          body: ListView(
            children: [
              // Consent status banner
              if (!adsService.hasUserConsent)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            languageProvider.translate('ads_consent_required'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        languageProvider.translate('ads_consent_required_desc'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Banner ads in grid
              SwitchListTile(
                title: Text(languageProvider.translate('ads_banner_grid')),
                subtitle: Text(languageProvider.translate('ads_banner_grid_desc')),
                value: adsService.bannerAdsInGridRaw,
                onChanged: adsService.hasUserConsent ? (value) {
                  adsService.setBannerAdsInGrid(value);
                } : null,
              ),
              
              // Banner ads above posts
              SwitchListTile(
                title: Text(languageProvider.translate('ads_banner_posts')),
                subtitle: Text(languageProvider.translate('ads_banner_posts_desc')),
                value: adsService.bannerAdsAbovePostsRaw,
                onChanged: adsService.hasUserConsent ? (value) {
                  adsService.setBannerAdsAbovePosts(value);
                } : null,
              ),
              
              // Interstitial ads
              SwitchListTile(
                title: Text(languageProvider.translate('ads_interstitial')),
                subtitle: Text(languageProvider.translate('ads_interstitial_desc')),
                value: adsService.interstitialAdsEnabledRaw,
                onChanged: adsService.hasUserConsent ? (value) {
                  adsService.setInterstitialAdsEnabled(value);
                } : null,
              ),
              
              const Divider(),
              
              // Show ad consent form
              ListTile(
                leading: const Icon(Icons.privacy_tip),
                title: Text(languageProvider.translate('ads_show_consent')),
                subtitle: Text(
                  adsService.hasUserConsent 
                    ? languageProvider.translate('ads_consent_granted')
                    : languageProvider.translate('ads_consent_not_granted'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showConsentForm(context),
              ),
              
              const SizedBox(height: 16),
              
              // Info about ads
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  languageProvider.translate('ads_info'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showConsentForm(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('ads_consent_title')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(languageProvider.translate('ads_consent_message')),
              const SizedBox(height: 16),
              Text(
                languageProvider.translate('ads_consent_details'),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              adsService.setUserConsent(false);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(languageProvider.translate('ads_consent_declined'))),
              );
            },
            child: Text(languageProvider.translate('decline')),
          ),
          ElevatedButton(
            onPressed: () {
              adsService.setUserConsent(true);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(languageProvider.translate('ads_consent_accepted'))),
              );
            },
            child: Text(languageProvider.translate('accept')),
          ),
        ],
      ),
    );
  }
}
