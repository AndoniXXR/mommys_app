import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/privacy_service.dart';
import 'pin_entry_view.dart';

class LockScreenView extends StatefulWidget {
  final VoidCallback onUnlocked;
  
  const LockScreenView({super.key, required this.onUnlocked});

  @override
  State<LockScreenView> createState() => _LockScreenViewState();
}

class _LockScreenViewState extends State<LockScreenView> {
  final PrivacyService _privacyService = PrivacyService();
  bool _hasPinSet = false;
  bool _biometricsEnabled = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkSecuritySettings();
  }

  Future<void> _checkSecuritySettings() async {
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString('app_pin');
    
    setState(() {
      _hasPinSet = pin != null && pin.isNotEmpty;
      _biometricsEnabled = _privacyService.enableBiometrics;
      _isLoading = false;
    });

    // If only biometrics is enabled (no PIN), try to authenticate immediately
    if (_biometricsEnabled && !_hasPinSet) {
      _tryBiometricAuth();
    }
  }

  Future<void> _tryBiometricAuth() async {
    final success = await _privacyService.authenticateWithBiometrics(
      reason: 'Usa tu huella o rostro para desbloquear App621',
    );
    if (success && mounted) {
      widget.onUnlocked();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // If PIN is set, show PIN entry (with optional biometrics)
    if (_hasPinSet) {
      return PinEntryView(
        onUnlocked: widget.onUnlocked,
        showBiometricOption: _biometricsEnabled,
      );
    }

    // If only biometrics (no PIN), show biometric unlock screen
    if (_biometricsEnabled) {
      return _buildBiometricOnlyScreen();
    }

    // Fallback - shouldn't happen, just unlock
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onUnlocked();
    });
    return const SizedBox.shrink();
  }

  Widget _buildBiometricOnlyScreen() {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.fingerprint,
                    size: 50,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 32),
                
                Text(
                  'App621',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                
                Text(
                  'Toca para desbloquear',
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 48),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _tryBiometricAuth,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Desbloquear con biometría'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
