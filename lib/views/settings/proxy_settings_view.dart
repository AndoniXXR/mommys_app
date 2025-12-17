import 'package:flutter/material.dart';
import '../../main.dart'; // Access languageProvider, proxyService

class ProxySettingsView extends StatefulWidget {
  const ProxySettingsView({super.key});

  @override
  State<ProxySettingsView> createState() => _ProxySettingsViewState();
}

class _ProxySettingsViewState extends State<ProxySettingsView> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _portController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isTesting = false;
  bool _obscurePassword = true;
  String? _testResultMessage;
  bool? _testSuccess;

  @override
  void initState() {
    super.initState();
    proxyService.addListener(_onServiceChanged);
    _loadCurrentConfig();
  }

  @override
  void dispose() {
    proxyService.removeListener(_onServiceChanged);
    _addressController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  void _loadCurrentConfig() {
    _addressController.text = proxyService.proxyAddress;
    _portController.text = proxyService.proxyPort.toString();
    _usernameController.text = proxyService.proxyUsername;
    _passwordController.text = proxyService.proxyPassword;
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) return;

    final port = int.tryParse(_portController.text) ?? 8080;
    
    await proxyService.saveProxyConfig(
      address: _addressController.text,
      port: port,
      username: _usernameController.text,
      password: _passwordController.text,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(languageProvider.translate('proxy_config_saved'))),
      );
      setState(() {
        _testResultMessage = null;
        _testSuccess = null;
      });
    }
  }

  Future<void> _testProxy() async {
    if (!_formKey.currentState!.validate()) return;

    // Save first before testing
    final port = int.tryParse(_portController.text) ?? 8080;
    await proxyService.saveProxyConfig(
      address: _addressController.text,
      port: port,
      username: _usernameController.text,
      password: _passwordController.text,
    );

    setState(() {
      _isTesting = true;
      _testResultMessage = null;
      _testSuccess = null;
    });

    final result = await proxyService.testProxy();

    if (mounted) {
      setState(() {
        _isTesting = false;
        _testSuccess = result.success;
        _testResultMessage = result.success
            ? languageProvider.translate('proxy_test_success')
            : '${languageProvider.translate('proxy_test_failed')}: ${result.message}';
      });
    }
  }

  Future<void> _clearProxy() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(languageProvider.translate('clear_proxy')),
        content: Text(languageProvider.translate('clear_proxy_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(languageProvider.translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(languageProvider.translate('clear')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await proxyService.clearProxy();
      _loadCurrentConfig();
      setState(() {
        _testResultMessage = null;
        _testSuccess = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.translate('proxy_settings')),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        actions: [
          if (proxyService.proxyAddress.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _clearProxy,
              tooltip: languageProvider.translate('clear_proxy'),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Main toggle
            SwitchListTile(
              title: Text(languageProvider.translate('enable_proxy')),
              subtitle: Text(
                proxyService.proxyTested
                    ? languageProvider.translate('proxy_tested_ready')
                    : languageProvider.translate('proxy_test_required'),
              ),
              value: proxyService.proxyEnabled,
              onChanged: proxyService.proxyTested
                  ? (value) => proxyService.setProxyEnabled(value)
                  : null,
            ),

            const Divider(height: 32),

            // Proxy configuration section
            Text(
              languageProvider.translate('proxy_configuration'),
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Proxy Address
            TextFormField(
              controller: _addressController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('proxy_address'),
                hintText: '192.168.1.1 or proxy.example.com',
                prefixIcon: const Icon(Icons.dns),
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return languageProvider.translate('field_required');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Proxy Port
            TextFormField(
              controller: _portController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('proxy_port'),
                hintText: '8080',
                prefixIcon: const Icon(Icons.numbers),
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return languageProvider.translate('field_required');
                }
                final port = int.tryParse(value);
                if (port == null || port < 1 || port > 65535) {
                  return languageProvider.translate('invalid_port');
                }
                return null;
              },
            ),

            const SizedBox(height: 24),

            // Authentication section
            Text(
              languageProvider.translate('proxy_authentication'),
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              languageProvider.translate('proxy_auth_optional'),
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),

            // Username
            TextFormField(
              controller: _usernameController,
              decoration: InputDecoration(
                labelText: languageProvider.translate('proxy_username'),
                prefixIcon: const Icon(Icons.person),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Password
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: languageProvider.translate('proxy_password'),
                prefixIcon: const Icon(Icons.lock),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Test result
            if (_testResultMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _testSuccess == true
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _testSuccess == true ? Colors.green : Colors.red,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _testSuccess == true ? Icons.check_circle : Icons.error,
                      color: _testSuccess == true ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _testResultMessage!,
                        style: TextStyle(
                          color: _testSuccess == true ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saveConfig,
                    icon: const Icon(Icons.save),
                    label: Text(languageProvider.translate('save')),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isTesting ? null : _testProxy,
                    icon: _isTesting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.speed),
                    label: Text(
                      _isTesting
                          ? languageProvider.translate('testing')
                          : languageProvider.translate('test_connection'),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Info note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      languageProvider.translate('proxy_info'),
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
