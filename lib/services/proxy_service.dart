import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ProxyService extends ChangeNotifier {
  static final ProxyService _instance = ProxyService._internal();
  factory ProxyService() => _instance;
  ProxyService._internal();

  // Proxy settings
  bool _proxyEnabled = false;
  String _proxyAddress = '';
  int _proxyPort = 8080;
  String _proxyUsername = '';
  String _proxyPassword = '';
  bool _proxyTested = false;

  // Getters
  bool get proxyEnabled => _proxyEnabled;
  String get proxyAddress => _proxyAddress;
  int get proxyPort => _proxyPort;
  String get proxyUsername => _proxyUsername;
  String get proxyPassword => _proxyPassword;
  bool get proxyTested => _proxyTested;

  /// Check if proxy has authentication
  bool get hasAuthentication => _proxyUsername.isNotEmpty && _proxyPassword.isNotEmpty;

  /// Get proxy URL string
  String get proxyUrl {
    if (_proxyAddress.isEmpty) return '';
    if (hasAuthentication) {
      return 'http://$_proxyUsername:$_proxyPassword@$_proxyAddress:$_proxyPort';
    }
    return 'http://$_proxyAddress:$_proxyPort';
  }

  /// Initialize the proxy service
  Future<void> init() async {
    await _loadSettings();
  }

  /// Load proxy settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _proxyEnabled = prefs.getBool('proxy_enabled') ?? false;
    _proxyAddress = prefs.getString('proxy_address') ?? '';
    _proxyPort = prefs.getInt('proxy_port') ?? 8080;
    _proxyUsername = prefs.getString('proxy_username') ?? '';
    _proxyPassword = prefs.getString('proxy_password') ?? '';
    _proxyTested = prefs.getBool('proxy_tested') ?? false;
    
    // Apply proxy if enabled
    if (_proxyEnabled && _proxyAddress.isNotEmpty) {
      _applyProxy();
    }
    
    notifyListeners();
  }

  /// Apply proxy to HTTP client
  void _applyProxy() {
    if (_proxyEnabled && _proxyAddress.isNotEmpty) {
      HttpOverrides.global = _ProxyHttpOverrides(
        proxyAddress: _proxyAddress,
        proxyPort: _proxyPort,
        username: _proxyUsername,
        password: _proxyPassword,
      );
    } else {
      HttpOverrides.global = null;
    }
  }

  /// Set proxy enabled state
  Future<void> setProxyEnabled(bool value) async {
    // Only allow enabling if proxy has been tested
    if (value && !_proxyTested) {
      return;
    }
    
    _proxyEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('proxy_enabled', value);
    
    _applyProxy();
    notifyListeners();
  }

  /// Save proxy configuration
  Future<void> saveProxyConfig({
    required String address,
    required int port,
    String username = '',
    String password = '',
  }) async {
    _proxyAddress = address.trim();
    _proxyPort = port;
    _proxyUsername = username.trim();
    _proxyPassword = password;
    _proxyTested = false; // Reset tested state when config changes
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('proxy_address', _proxyAddress);
    await prefs.setInt('proxy_port', _proxyPort);
    await prefs.setString('proxy_username', _proxyUsername);
    await prefs.setString('proxy_password', _proxyPassword);
    await prefs.setBool('proxy_tested', false);
    
    // Disable proxy until tested
    if (_proxyEnabled) {
      _proxyEnabled = false;
      await prefs.setBool('proxy_enabled', false);
      HttpOverrides.global = null;
    }
    
    notifyListeners();
  }

  /// Test proxy connection
  Future<ProxyTestResult> testProxy() async {
    if (_proxyAddress.isEmpty) {
      return ProxyTestResult(success: false, message: 'Proxy address is empty');
    }

    try {
      // Temporarily apply proxy for testing
      final testOverrides = _ProxyHttpOverrides(
        proxyAddress: _proxyAddress,
        proxyPort: _proxyPort,
        username: _proxyUsername,
        password: _proxyPassword,
      );
      
      final previousOverrides = HttpOverrides.current;
      HttpOverrides.global = testOverrides;
      
      try {
        // Try to connect to a known endpoint
        final response = await http.get(
          Uri.parse('https://e621.net/'),
        ).timeout(const Duration(seconds: 10));
        
        if (response.statusCode == 200 || response.statusCode == 403) {
          // 403 is ok - it means we reached the server (might need cloudflare)
          _proxyTested = true;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('proxy_tested', true);
          notifyListeners();
          
          return ProxyTestResult(
            success: true,
            message: 'Proxy connection successful',
            statusCode: response.statusCode,
          );
        } else {
          return ProxyTestResult(
            success: false,
            message: 'Unexpected response: ${response.statusCode}',
            statusCode: response.statusCode,
          );
        }
      } finally {
        // Restore previous proxy state
        if (_proxyEnabled) {
          HttpOverrides.global = testOverrides;
        } else {
          HttpOverrides.global = previousOverrides;
        }
      }
    } on SocketException catch (e) {
      return ProxyTestResult(
        success: false,
        message: 'Connection failed: ${e.message}',
      );
    } on HttpException catch (e) {
      return ProxyTestResult(
        success: false,
        message: 'HTTP error: ${e.message}',
      );
    } catch (e) {
      return ProxyTestResult(
        success: false,
        message: 'Error: ${e.toString()}',
      );
    }
  }

  /// Clear proxy configuration
  Future<void> clearProxy() async {
    _proxyEnabled = false;
    _proxyAddress = '';
    _proxyPort = 8080;
    _proxyUsername = '';
    _proxyPassword = '';
    _proxyTested = false;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('proxy_enabled', false);
    await prefs.setString('proxy_address', '');
    await prefs.setInt('proxy_port', 8080);
    await prefs.setString('proxy_username', '');
    await prefs.setString('proxy_password', '');
    await prefs.setBool('proxy_tested', false);
    
    HttpOverrides.global = null;
    notifyListeners();
  }
}

/// Result of a proxy test
class ProxyTestResult {
  final bool success;
  final String message;
  final int? statusCode;

  ProxyTestResult({
    required this.success,
    required this.message,
    this.statusCode,
  });
}

/// Custom HTTP overrides for proxy support
class _ProxyHttpOverrides extends HttpOverrides {
  final String proxyAddress;
  final int proxyPort;
  final String? username;
  final String? password;

  _ProxyHttpOverrides({
    required this.proxyAddress,
    required this.proxyPort,
    this.username,
    this.password,
  });

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    
    client.findProxy = (uri) {
      return 'PROXY $proxyAddress:$proxyPort';
    };
    
    // Add authentication if provided
    if (username != null && username!.isNotEmpty && 
        password != null && password!.isNotEmpty) {
      client.addProxyCredentials(
        proxyAddress,
        proxyPort,
        'basic',
        HttpClientBasicCredentials(username!, password!),
      );
    }
    
    return client;
  }
}
