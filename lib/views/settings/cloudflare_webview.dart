import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';

class CloudflareWebView extends StatefulWidget {
  const CloudflareWebView({super.key});

  @override
  State<CloudflareWebView> createState() => _CloudflareWebViewState();
}

class _CloudflareWebViewState extends State<CloudflareWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String _currentUrl = '';
  bool _challengeCompleted = false;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<String> _getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final is18Plus = prefs.getBool('is_18_plus') ?? false;
    if (!is18Plus) {
      return 'https://e926.net';
    }
    return prefs.getString('selected_host') ?? 'https://e621.net';
  }

  Future<void> _initWebView() async {
    final baseUrl = await _getBaseUrl();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _currentUrl = url;
            });
          },
          onPageFinished: (String url) async {
            setState(() {
              _isLoading = false;
              _currentUrl = url;
            });
            
            // Check if we've successfully loaded the main page (not a challenge page)
            if (url.contains('e621.net') || url.contains('e926.net')) {
              // Get cookies from the page
              final cookies = await _controller.runJavaScriptReturningResult(
                'document.cookie'
              );
              
              // Check if we have valid cookies (cf_clearance indicates Cloudflare passed)
              final cookieString = cookies.toString();
              if (cookieString.contains('cf_clearance') || 
                  !cookieString.contains('__cf_bm')) {
                // Cloudflare challenge likely completed
                await _saveCookies(cookieString);
                setState(() {
                  _challengeCompleted = true;
                });
              }
            }
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('WebView error: ${error.description}');
          },
        ),
      )
      ..clearCache()
      ..clearLocalStorage()
      ..loadRequest(Uri.parse(baseUrl));
    
    setState(() {});
  }

  Future<void> _saveCookies(String cookies) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cloudflare_cookies', cookies);
    await prefs.setInt('cloudflare_cookies_timestamp', DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> _clearCookies() async {
    await _controller.clearCache();
    await _controller.clearLocalStorage();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cloudflare_cookies');
    await prefs.remove('cloudflare_cookies_timestamp');
    
    // Reload
    final baseUrl = await _getBaseUrl();
    await _controller.loadRequest(Uri.parse(baseUrl));
    
    setState(() {
      _challengeCompleted = false;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.translate('cookies_cleared'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('reload_cookies')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final baseUrl = await _getBaseUrl();
              _controller.loadRequest(Uri.parse(baseUrl));
            },
            tooltip: languageProvider.translate('refresh'),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearCookies,
            tooltip: languageProvider.translate('clear_cookies'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Status bar
          Container(
            padding: const EdgeInsets.all(12),
            color: _challengeCompleted 
                ? Colors.green.withOpacity(0.2) 
                : Theme.of(context).colorScheme.surfaceVariant,
            child: Row(
              children: [
                Icon(
                  _challengeCompleted ? Icons.check_circle : Icons.info_outline,
                  color: _challengeCompleted ? Colors.green : Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _challengeCompleted 
                        ? languageProvider.translate('cloudflare_passed')
                        : languageProvider.translate('cloudflare_instructions'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          // Loading indicator
          if (_isLoading)
            const LinearProgressIndicator(),
          // WebView
          Expanded(
            child: WebViewWidget(controller: _controller),
          ),
          // Bottom bar with done button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context, _challengeCompleted);
                  },
                  child: Text(
                    _challengeCompleted 
                        ? languageProvider.translate('done')
                        : languageProvider.translate('close'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
