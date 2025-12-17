import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/privacy_service.dart';

class PinEntryView extends StatefulWidget {
  final VoidCallback onUnlocked;
  final bool showBiometricOption;
  
  const PinEntryView({
    super.key, 
    required this.onUnlocked,
    this.showBiometricOption = false,
  });

  @override
  State<PinEntryView> createState() => _PinEntryViewState();
}

class _PinEntryViewState extends State<PinEntryView> {
  final PrivacyService _privacyService = PrivacyService();
  String _enteredPin = '';
  String? _errorMessage;
  int _attempts = 0;
  final int _pinLength = 4;
  final int _maxAttempts = 5;

  @override
  void initState() {
    super.initState();
    // Try biometric auth automatically if enabled
    if (widget.showBiometricOption) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryBiometricAuth();
      });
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

  void _onNumberPressed(String number) {
    if (_enteredPin.length < _pinLength) {
      setState(() {
        _enteredPin += number;
        _errorMessage = null;
      });
      
      if (_enteredPin.length == _pinLength) {
        _verifyPin();
      }
    }
  }

  void _onBackspacePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _errorMessage = null;
      });
    }
  }

  Future<void> _verifyPin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPin = prefs.getString('app_pin') ?? '';
    
    if (_enteredPin == savedPin) {
      _privacyService.unlockApp();
      widget.onUnlocked();
    } else {
      _attempts++;
      setState(() {
        if (_attempts >= _maxAttempts) {
          _errorMessage = 'Demasiados intentos fallidos. Intenta más tarde.';
        } else {
          _errorMessage = 'PIN incorrecto. ${_maxAttempts - _attempts} intentos restantes.';
        }
        _enteredPin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            
            // App icon/logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.lock_outline,
                size: 40,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            
            // Title
            Text(
              'App621',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            
            Text(
              'Ingresa tu PIN para desbloquear',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 32),
            
            // PIN dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pinLength, (index) {
                final isFilled = index < _enteredPin.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? colorScheme.primary : Colors.transparent,
                    border: Border.all(
                      color: colorScheme.primary,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            
            // Error message
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            
            const Spacer(),
            
            // Number pad
            _buildNumberPad(colorScheme),
            
            // Biometric button
            if (widget.showBiometricOption) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: _tryBiometricAuth,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Usar biometría'),
              ),
            ],
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberPad(ColorScheme colorScheme) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3'].map((n) => _buildNumberButton(n, colorScheme)).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6'].map((n) => _buildNumberButton(n, colorScheme)).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9'].map((n) => _buildNumberButton(n, colorScheme)).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 80, height: 80),
            _buildNumberButton('0', colorScheme),
            SizedBox(
              width: 80,
              height: 80,
              child: IconButton(
                onPressed: _onBackspacePressed,
                icon: Icon(
                  Icons.backspace_outlined,
                  color: colorScheme.onSurface,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNumberButton(String number, ColorScheme colorScheme) {
    return SizedBox(
      width: 80,
      height: 80,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _attempts >= _maxAttempts ? null : () => _onNumberPressed(number),
          borderRadius: BorderRadius.circular(40),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: colorScheme.outline.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w400,
                  color: _attempts >= _maxAttempts 
                      ? colorScheme.onSurface.withOpacity(0.3)
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
