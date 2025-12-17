import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../main.dart';

class StorageSettingsView extends StatefulWidget {
  const StorageSettingsView({super.key});

  @override
  State<StorageSettingsView> createState() => _StorageSettingsViewState();
}

class _StorageSettingsViewState extends State<StorageSettingsView> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: storageService,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(languageProvider.translate('storage_and_downloads')),
          ),
          body: ListView(
            children: [
              // Custom location section
              _buildSectionHeader(languageProvider.translate('storage_location_section')),
              
              // Use custom location
              SwitchListTile(
                title: Text(languageProvider.translate('storage_use_custom_location')),
                subtitle: Text(languageProvider.translate('storage_use_custom_location_desc')),
                value: storageService.useCustomLocation,
                onChanged: (value) {
                  storageService.setUseCustomLocation(value);
                },
              ),
              
              // Custom download path
              ListTile(
                enabled: storageService.useCustomLocation,
                title: Text(languageProvider.translate('storage_custom_path')),
                subtitle: Text(
                  storageService.customDownloadPath.isEmpty 
                    ? languageProvider.translate('storage_no_path_selected')
                    : storageService.customDownloadPath,
                  style: TextStyle(
                    color: storageService.useCustomLocation 
                      ? null 
                      : Theme.of(context).disabledColor,
                  ),
                ),
                trailing: Icon(
                  Icons.folder_open,
                  color: storageService.useCustomLocation 
                    ? Theme.of(context).colorScheme.primary 
                    : Theme.of(context).disabledColor,
                ),
                onTap: storageService.useCustomLocation ? () async {
                  String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
                  if (selectedDirectory != null) {
                    await storageService.setCustomDownloadPath(selectedDirectory);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${languageProvider.translate('storage_path_set')}: $selectedDirectory')),
                      );
                    }
                  }
                } : null,
              ),
              
              const Divider(),
              
              // Downloads section
              _buildSectionHeader(languageProvider.translate('storage_downloads_section')),
              
              // Overwrite downloads
              SwitchListTile(
                title: Text(languageProvider.translate('storage_overwrite_downloads')),
                subtitle: Text(languageProvider.translate('storage_overwrite_downloads_desc')),
                value: storageService.overwriteDownloads,
                onChanged: (value) {
                  storageService.setOverwriteDownloads(value);
                },
              ),
              
              // Filename template
              ListTile(
                title: Text(languageProvider.translate('storage_filename_template')),
                subtitle: Text(storageService.filenameTemplate),
                trailing: const Icon(Icons.edit),
                onTap: () => _showFilenameTemplateDialog(),
              ),
              
              // Hide downloaded posts
              SwitchListTile(
                title: Text(languageProvider.translate('storage_hide_downloads')),
                subtitle: Text(languageProvider.translate('storage_hide_downloads_desc')),
                value: storageService.hideDownloadedPosts,
                onChanged: (value) {
                  storageService.setHideDownloadedPosts(value);
                },
              ),
              
              const Divider(),
              
              // Cache section
              _buildSectionHeader(languageProvider.translate('storage_cache_section')),
              
              // Limit cache size
              SwitchListTile(
                title: Text(languageProvider.translate('storage_limit_cache')),
                subtitle: Text(languageProvider.translate('storage_limit_cache_desc')),
                value: storageService.limitCacheSize,
                onChanged: (value) {
                  storageService.setLimitCacheSize(value);
                },
              ),
              
              // Cache size slider
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${languageProvider.translate('storage_cache_limit')}: ${storageService.cacheSizeMb} MB',
                      style: TextStyle(
                        color: storageService.limitCacheSize 
                          ? null 
                          : Theme.of(context).disabledColor,
                      ),
                    ),
                    Slider(
                      value: storageService.cacheSizeMb.toDouble(),
                      min: 15,
                      max: 2048,
                      divisions: 100,
                      label: '${storageService.cacheSizeMb} MB',
                      onChanged: storageService.limitCacheSize ? (value) {
                        storageService.setCacheSizeMb(value.round());
                      } : null,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '15 MB',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                        Text(
                          '2 GB',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Clear cache button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(languageProvider.translate('storage_clear_cache')),
                        content: Text(languageProvider.translate('storage_clear_cache_confirm')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(languageProvider.translate('cancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(languageProvider.translate('confirm')),
                          ),
                        ],
                      ),
                    );
                    
                    if (confirmed == true && mounted) {
                      // Clear image cache
                      PaintingBinding.instance.imageCache.clear();
                      PaintingBinding.instance.imageCache.clearLiveImages();
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(languageProvider.translate('storage_cache_cleared'))),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_sweep),
                  label: Text(languageProvider.translate('storage_clear_cache')),
                ),
              ),
              
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  void _showFilenameTemplateDialog() {
    final controller = TextEditingController(text: storageService.filenameTemplate);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('storage_filename_template')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: languageProvider.translate('storage_template'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                languageProvider.translate('storage_available_placeholders'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildPlaceholderChip('%id%', languageProvider.translate('storage_placeholder_id')),
              _buildPlaceholderChip('%md5%', languageProvider.translate('storage_placeholder_md5')),
              _buildPlaceholderChip('%artist%', languageProvider.translate('storage_placeholder_artist')),
              _buildPlaceholderChip('%characters%', languageProvider.translate('storage_placeholder_characters')),
              _buildPlaceholderChip('%copyright%', languageProvider.translate('storage_placeholder_copyright')),
              _buildPlaceholderChip('%species%', languageProvider.translate('storage_placeholder_species')),
              _buildPlaceholderChip('%rating%', languageProvider.translate('storage_placeholder_rating')),
              _buildPlaceholderChip('%score%', languageProvider.translate('storage_placeholder_score')),
              _buildPlaceholderChip('%date%', languageProvider.translate('storage_placeholder_date')),
              _buildPlaceholderChip('%ext%', languageProvider.translate('storage_placeholder_ext')),
              const SizedBox(height: 8),
              Text(
                languageProvider.translate('storage_subfolder_hint'),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                languageProvider.translate('storage_example'),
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
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.translate('cancel')),
          ),
          TextButton(
            onPressed: () {
              storageService.setFilenameTemplate(controller.text);
              Navigator.pop(context);
            },
            child: Text(languageProvider.translate('save')),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderChip(String placeholder, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              placeholder,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
