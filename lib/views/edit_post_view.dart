import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../main.dart';

class EditPostView extends StatefulWidget {
  final Post post;

  const EditPostView({super.key, required this.post});

  @override
  State<EditPostView> createState() => _EditPostViewState();
}

class _EditPostViewState extends State<EditPostView> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _editReasonController;
  late TextEditingController _artistTagsController;
  late TextEditingController _copyrightTagsController;
  late TextEditingController _characterTagsController;
  late TextEditingController _speciesTagsController;
  late TextEditingController _generalTagsController;
  late TextEditingController _metaTagsController;
  late TextEditingController _loreTagsController;
  late TextEditingController _sourceController;
  late TextEditingController _descriptionController;
  late TextEditingController _parentIdController;
  
  String _selectedRating = 's';
  bool _isSubmitting = false;
  
  // Video player controllers
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  bool _isVideoInitialized = false;

  @override
  void initState() {
    super.initState();
    _editReasonController = TextEditingController();
    _artistTagsController = TextEditingController(text: widget.post.tags.artist.join(' '));
    _copyrightTagsController = TextEditingController(text: widget.post.tags.copyright.join(' '));
    _characterTagsController = TextEditingController(text: widget.post.tags.character.join(' '));
    _speciesTagsController = TextEditingController(text: widget.post.tags.species.join(' '));
    _generalTagsController = TextEditingController(text: widget.post.tags.general.join(' '));
    _metaTagsController = TextEditingController(text: widget.post.tags.meta.join(' '));
    _loreTagsController = TextEditingController(text: widget.post.tags.lore.join(' '));
    _sourceController = TextEditingController(text: widget.post.sources.join('\n'));
    _descriptionController = TextEditingController(text: widget.post.description);
    _parentIdController = TextEditingController(); // Parent ID not available in model
    _selectedRating = widget.post.rating;
    
    // Initialize video if needed
    if (['webm', 'mp4'].contains(widget.post.file.ext)) {
      _initializeVideoPlayer();
    }
  }
  
  Future<void> _initializeVideoPlayer() async {
    // For videos, always use file.url (the actual video file)
    final url = widget.post.file.url;
    if (url == null) return;
    
    try {
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(url),
        httpHeaders: {'User-Agent': 'App621/0.0.1 (by Loona on e621)'},
      );
      
      await _videoPlayerController!.initialize();
      await _videoPlayerController!.setVolume(0.0); // Muted by default in edit view
      await _videoPlayerController!.setLooping(true);
      
      if (mounted) {
        _chewieController = ChewieController(
          videoPlayerController: _videoPlayerController!,
          autoPlay: false,
          looping: true,
          allowMuting: true,
          allowFullScreen: false,
          showControls: true,
          showControlsOnInitialize: true,
          hideControlsTimer: const Duration(seconds: 3),
          materialProgressColors: ChewieProgressColors(
            playedColor: Colors.blue,
            handleColor: Colors.blue,
            backgroundColor: Colors.grey,
            bufferedColor: Colors.lightBlue,
          ),
        );
        
        setState(() => _isVideoInitialized = true);
      }
    } catch (e) {
      debugPrint('Error initializing video: $e');
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoPlayerController?.dispose();
    _editReasonController.dispose();
    _artistTagsController.dispose();
    _copyrightTagsController.dispose();
    _characterTagsController.dispose();
    _speciesTagsController.dispose();
    _generalTagsController.dispose();
    _metaTagsController.dispose();
    _loreTagsController.dispose();
    _sourceController.dispose();
    _descriptionController.dispose();
    _parentIdController.dispose();
    super.dispose();
  }

  String _buildTagString() {
    final tags = <String>[];
    
    if (_artistTagsController.text.isNotEmpty) {
      tags.addAll(_artistTagsController.text.split(RegExp(r'\s+')));
    }
    if (_copyrightTagsController.text.isNotEmpty) {
      tags.addAll(_copyrightTagsController.text.split(RegExp(r'\s+')));
    }
    if (_characterTagsController.text.isNotEmpty) {
      tags.addAll(_characterTagsController.text.split(RegExp(r'\s+')));
    }
    if (_speciesTagsController.text.isNotEmpty) {
      tags.addAll(_speciesTagsController.text.split(RegExp(r'\s+')));
    }
    if (_generalTagsController.text.isNotEmpty) {
      tags.addAll(_generalTagsController.text.split(RegExp(r'\s+')));
    }
    if (_metaTagsController.text.isNotEmpty) {
      tags.addAll(_metaTagsController.text.split(RegExp(r'\s+')));
    }
    if (_loreTagsController.text.isNotEmpty) {
      tags.addAll(_loreTagsController.text.split(RegExp(r'\s+')));
    }
    
    return tags.where((t) => t.isNotEmpty).join(' ');
  }

  Future<void> _submitEdit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final success = await _apiService.updatePost(
        postId: widget.post.id,
        tagString: _buildTagString(),
        rating: _selectedRating,
        source: _sourceController.text,
        description: _descriptionController.text,
        parentId: _parentIdController.text.isNotEmpty 
            ? int.tryParse(_parentIdController.text) 
            : null,
        editReason: _editReasonController.text.isNotEmpty 
            ? _editReasonController.text 
            : null,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(languageProvider.translate('post_updated'))),
          );
          Navigator.pop(context, true); // Return true to indicate success
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(languageProvider.translate('post_update_failed'))),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('error')}: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _openTaggingGuide() async {
    final url = Uri.parse('https://e621.net/help/tagging_checklist');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${languageProvider.translate('could_not_open')}: $e')),
        );
      }
    }
  }

  Widget _buildMediaPreview() {
    final isVideo = ['webm', 'mp4'].contains(widget.post.file.ext);
    final isGif = widget.post.file.ext == 'gif';
    
    // For videos, use the video player if initialized
    if (isVideo && _isVideoInitialized && _chewieController != null) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 250,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                child: Chewie(controller: _chewieController!),
              ),
              // Dimensions badge - positioned top-left to avoid video controls
              Positioned(
                top: 8,
                left: 8,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${widget.post.file.width} × ${widget.post.file.height}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    // For GIFs, load the animated version
    String? mediaUrl;
    if (isGif) {
      mediaUrl = widget.post.file.url ?? widget.post.sample.url;
    } else {
      mediaUrl = widget.post.sample.url ?? widget.post.preview.url;
    }
    
    if (mediaUrl == null) {
      return Card(
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: Icon(Icons.image_not_supported, size: 48),
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 250,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Image/GIF preview
            Image.network(
              mediaUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded / 
                            loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(
                    child: Icon(Icons.error_outline, size: 48),
                  ),
                );
              },
            ),
            // Video loading indicator (when video is still initializing)
            if (isVideo && !_isVideoInitialized)
              Positioned.fill(
                child: Container(
                  color: Colors.black45,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
            // Type indicator badge for GIF
            if (isGif)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.gif,
                        color: Colors.white,
                        size: 16,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'GIF',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // Dimensions badge
            Positioned(
              bottom: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${widget.post.file.width} × ${widget.post.file.height}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${languageProvider.translate('edit_post')} #${widget.post.id}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isSubmitting)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _submitEdit,
              tooltip: languageProvider.translate('save'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Media Preview
            _buildMediaPreview(),
            const SizedBox(height: 16),
            
            // Tagging Guide Link
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: InkWell(
                onTap: _openTaggingGuide,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              languageProvider.translate('tagging_guidelines'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            ),
                            Text(
                              'https://e621.net/help/tagging_checklist',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.open_in_new,
                        size: 18,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Edit Reason
            TextFormField(
              controller: _editReasonController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('edit_reason'),
                hintText: languageProvider.translate('edit_reason_hint'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.edit_note),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),

            // Rating
            Text(
              languageProvider.translate('rating'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: Text(languageProvider.translate('rating_safe')),
                    subtitle: Text(languageProvider.translate('rating_safe_desc')),
                    value: 's',
                    groupValue: _selectedRating,
                    onChanged: (value) => setState(() => _selectedRating = value!),
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    title: Text(languageProvider.translate('rating_questionable')),
                    subtitle: Text(languageProvider.translate('rating_questionable_desc')),
                    value: 'q',
                    groupValue: _selectedRating,
                    onChanged: (value) => setState(() => _selectedRating = value!),
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    title: Text(languageProvider.translate('rating_explicit')),
                    subtitle: Text(languageProvider.translate('rating_explicit_desc')),
                    value: 'e',
                    groupValue: _selectedRating,
                    onChanged: (value) => setState(() => _selectedRating = value!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tags Section
            Text(
              languageProvider.translate('tags'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),

            // Artist Tags
            _buildTagField(
              controller: _artistTagsController,
              label: languageProvider.translate('artist'),
              icon: Icons.brush,
              color: Colors.yellow,
            ),
            const SizedBox(height: 12),

            // Copyright Tags
            _buildTagField(
              controller: _copyrightTagsController,
              label: languageProvider.translate('copyright'),
              icon: Icons.copyright,
              color: Colors.purple,
            ),
            const SizedBox(height: 12),

            // Character Tags
            _buildTagField(
              controller: _characterTagsController,
              label: languageProvider.translate('character'),
              icon: Icons.person,
              color: Colors.green,
            ),
            const SizedBox(height: 12),

            // Species Tags
            _buildTagField(
              controller: _speciesTagsController,
              label: languageProvider.translate('species'),
              icon: Icons.pets,
              color: Colors.orange,
            ),
            const SizedBox(height: 12),

            // General Tags
            _buildTagField(
              controller: _generalTagsController,
              label: languageProvider.translate('general'),
              icon: Icons.label,
              color: Colors.blue,
            ),
            const SizedBox(height: 12),

            // Meta Tags
            _buildTagField(
              controller: _metaTagsController,
              label: languageProvider.translate('meta'),
              icon: Icons.info,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),

            // Lore Tags
            _buildTagField(
              controller: _loreTagsController,
              label: languageProvider.translate('lore'),
              icon: Icons.book,
              color: Colors.teal,
            ),
            const SizedBox(height: 24),

            // Sources
            Text(
              languageProvider.translate('sources'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _sourceController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('sources_hint'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.link),
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 24),

            // Description
            Text(
              languageProvider.translate('description'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('description_hint'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.description),
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 24),

            // Parent ID
            Text(
              languageProvider.translate('parent_id'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _parentIdController,
              decoration: InputDecoration(
                hintText: languageProvider.translate('parent_id_hint'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.account_tree),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitEdit,
              icon: _isSubmitting 
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(languageProvider.translate('save_changes')),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildTagField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: languageProvider.translate('tags_separated_by_spaces'),
        border: const OutlineInputBorder(),
        prefixIcon: Icon(icon, color: color),
      ),
      maxLines: 3,
      minLines: 1,
    );
  }
}
