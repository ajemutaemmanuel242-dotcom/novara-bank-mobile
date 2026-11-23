
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _isConfirming = false;
  bool _isPinVisible = false;

  static const Color primaryColor = Color(0xFF1646D8);
  static const Color backgroundColor = Color(0xFF0B1020);

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _continue() {
    final pin = _pinController.text;
    final confirmPin = _confirmPinController.text;

    if (pin.length != 4) {
      _showMessage('Please enter a 4-digit PIN.');
      return;
    }

    if (pin.length == 4 &&
        RegExp(r'^(\d)\1{3}$').hasMatch(pin)) {
      _showMessage('Please choose a less predictable PIN.');
      return;
    }

    if (!_isConfirming) {
      setState(() {
        _isConfirming = true;
      });
      return;
    }

    if (confirmPin.length != 4) {
      _showMessage('Please confirm your 4-digit PIN.');
      return;
    }

    if (pin != confirmPin) {
      _showMessage('PINs do not match. Please try again.');
      _confirmPinController.clear();
      return;
    }

    _showMessage(
      'PIN validated. Connect your secure backend to save it.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _isConfirming
        ? _confirmPinController
        : _pinController;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () {
            if (_isConfirming) {
              setState(() {
                _isConfirming = false;
                _confirmPinController.clear();
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 25),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 38,
                  color: Color(0xFF7EA5FF),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                _isConfirming
                    ? 'Confirm your PIN'
                    : 'Create your PIN',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isConfirming
                    ? 'Enter the same 4-digit PIN again.'
                    : 'Create a secure PIN to authorize transactions.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFADB8D0),
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 42),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                obscureText: !_isPinVisible,
                maxLength: 4,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  letterSpacing: 18,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '••••',
                  hintStyle: const TextStyle(
                    color: Color(0xFF64708A),
                    letterSpacing: 12,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF151D31),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _isPinVisible = !_isPinVisible;
                      });
                    },
                    icon: Icon(
                      _isPinVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.white60,
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _continue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    _isConfirming ? 'Confirm PIN' : 'Continue',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Never share your transaction PIN with anyone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFADB8D0),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
