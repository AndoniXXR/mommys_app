import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinSetupView extends StatefulWidget {
  final bool isConfirming;
  final String? firstPin;
  final VoidCallback? onPinSet;
  
  const PinSetupView({
    super.key, 
    this.isConfirming = false, 
    this.firstPin,
    this.onPinSet,
  });

  @override
  State<PinSetupView> createState() => _PinSetupViewState();
}

class _PinSetupViewState extends State<PinSetupView> {
  String _enteredPin = '';
  String? _errorMessage;
  final int _pinLength = 4;

  void _onNumberPressed(String number) {
    if (_enteredPin.length < _pinLength) {
      setState(() {
        _enteredPin += number;
        _errorMessage = null;
      });
      
      if (_enteredPin.length == _pinLength) {
        _handlePinComplete();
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

  void _handlePinComplete() async {
    if (widget.isConfirming) {
      // Confirming the PIN
      if (_enteredPin == widget.firstPin) {
        // PINs match, save it
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_pin', _enteredPin);
        await prefs.setBool('pin_on_launch', true);
        
        if (mounted) {
          widget.onPinSet?.call();
          Navigator.pop(context, true);
        }
      } else {
        setState(() {
          _errorMessage = 'Los PINs no coinciden. Intenta de nuevo.';
          _enteredPin = '';
        });
      }
    } else {
      // First PIN entry, go to confirmation
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PinSetupView(
            isConfirming: true,
            firstPin: _enteredPin,
            onPinSet: widget.onPinSet,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.isConfirming ? 'Confirmar PIN' : 'Crear PIN'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            
            // Icon
            Icon(
              Icons.lock_outline,
              size: 60,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 24),
            
            // Title
            Text(
              widget.isConfirming ? 'Confirma tu PIN' : 'Ingresa un PIN de 4 dígitos',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            
            Text(
              widget.isConfirming 
                  ? 'Vuelve a ingresar el PIN para confirmar' 
                  : 'Este PIN se usará para desbloquear la app',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurface.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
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
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 14),
              ),
            ],
            
            const Spacer(),
            
            // Number pad
            _buildNumberPad(colorScheme),
            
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
            // Empty space
            const SizedBox(width: 80, height: 80),
            _buildNumberButton('0', colorScheme),
            // Backspace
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
          onTap: () => _onNumberPressed(number),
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
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
