import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../models/wiki_page.dart';
import '../main.dart'; // Access languageProvider

class WikiView extends StatefulWidget {
  final String tagName;

  const WikiView({super.key, required this.tagName});

  @override
  State<WikiView> createState() => _WikiViewState();
}

class _WikiViewState extends State<WikiView> {
  final ApiService _apiService = ApiService();
  WikiPage? _wikiPage;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadWikiPage();
  }

  Future<void> _loadWikiPage() async {
    try {
      final page = await _apiService.fetchWikiPage(widget.tagName);
      if (mounted) {
        setState(() {
          _wikiPage = page;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  String _formatDText(String dtext) {
    // Basic DText to Markdown conversion
    
    // Headers h1. to h6.
    dtext = dtext.replaceAllMapped(RegExp(r'^h([1-6])\.\s+(.+)$', multiLine: true), (match) {
      return '${'#' * int.parse(match.group(1)!)} ${match.group(2)}';
    });

    // Bold [b]text[/b] -> **text**
    dtext = dtext.replaceAll(RegExp(r'\[b\](.*?)\[/b\]'), '**\$1**');
    
    // Italic [i]text[/i] -> *text*
    dtext = dtext.replaceAll(RegExp(r'\[i\](.*?)\[/i\]'), '*\$1*');

    // Links [[link]] -> [link](link)
    dtext = dtext.replaceAllMapped(RegExp(r'\[\[(.*?)\]\]'), (match) {
      final content = match.group(1)!;
      if (content.contains('|')) {
        final parts = content.split('|');
        return '[${parts[1]}](${parts[0]})';
      }
      return '[$content]($content)';
    });

    // External links "text":url -> [text](url)
    dtext = dtext.replaceAllMapped(RegExp(r'"(.*?)":(https?://\S+)'), (match) {
      return '[${match.group(1)}](${match.group(2)})';
    });

    // Thumbs (remove for now or replace with placeholder)
    dtext = dtext.replaceAll(RegExp(r'thumb #\d+'), '');

    return dtext;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageProvider,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text('${languageProvider.translate('wiki_title')}: ${widget.tagName}'),
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                  ? Center(child: Text('${languageProvider.translate('wiki_error')}: $_errorMessage'))
                  : _wikiPage == null
                      ? Center(child: Text(languageProvider.translate('wiki_not_found')))
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _wikiPage!.title.toUpperCase(),
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${languageProvider.translate('created_by')} ${_wikiPage!.creatorName} ${languageProvider.translate('on_date')} ${_wikiPage!.updatedAt.toString().split(' ')[0]}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const Divider(),
                              MarkdownBody(
                                data: _formatDText(_wikiPage!.body),
                                onTapLink: (text, href, title) {
                                  if (href != null) {
                                    if (href.startsWith('http')) {
                                      launchUrl(Uri.parse(href));
                                    } else {
                                      // Handle internal wiki links - maybe navigate to another WikiView?
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => WikiView(tagName: href),
                                        ),
                                      );
                                    }
                                  }
                                },
                                styleSheet: MarkdownStyleSheet(
                                  p: const TextStyle(fontSize: 16),
                                  h1: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                                  h2: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                  h3: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                  h4: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),
        );
      },
    );
  }
}
