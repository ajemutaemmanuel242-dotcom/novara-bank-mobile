import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_service.dart';

class TransactionPinScreen extends StatefulWidget {
  final String token;

  const TransactionPinScreen({
    super.key,
    required this.token,
  });

  @override
  State<TransactionPinScreen> createState() =>
      _TransactionPinScreenState();
}

class _TransactionPinScreenState extends State<TransactionPinScreen> {
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  static const Color primaryColor = Color(0xFF145C42);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color textColor = Color(0xFF202936);
  static const Color mutedColor = Color(0xFF7A8494);

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isPinSet = false;
  bool _isLocked = false;
  bool _isPinVisible = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPinStatus();
  }

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _loadPinStatus() async {
    if (widget.token.trim().isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Your session has expired. Please log in again.';
      });
      return;
    }

    try {
      final response = await ApiService.getPinStatus(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _isPinSet = response['pinSet'] == true;
        _isLocked = response['locked'] == true;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  bool _isValidPin(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      return false;
    }

    if (RegExp(r'^(\d)\1{3}$').hasMatch(pin)) {
      return false;
    }

    final digits = pin.split('').map(int.parse).toList();

    bool ascending = true;
    bool descending = true;

    for (int i = 1; i < digits.length; i++) {
      if (digits[i] != digits[i - 1] + 1) {
        ascending = false;
      }

      if (digits[i] != digits[i - 1] - 1) {
        descending = false;
      }
    }

    return !ascending && !descending;
  }

  Future<void> _savePin() async {
    if (_isLocked) {
      _showMessage(
        'Your transaction PIN is temporarily locked. Please try again later.',
        isError: true,
      );
      return;
    }

    final currentPin = _currentPinController.text.trim();
    final newPin = _newPinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (_isPinSet && currentPin.length != 4) {
      _showMessage('Enter your current 4-digit PIN.', isError: true);
      return;
    }

    if (newPin.length != 4) {
      _showMessage('Enter a new 4-digit PIN.', isError: true);
      return;
    }

    if (!_isValidPin(newPin)) {
      _showMessage(
        'Choose a less predictable PIN. Avoid repeated or sequential digits.',
        isError: true,
      );
      return;
    }

    if (confirmPin.length != 4) {
      _showMessage('Confirm your new 4-digit PIN.', isError: true);
      return;
    }

    if (newPin != confirmPin) {
      _showMessage('Your PIN entries do not match.', isError: true);
      _confirmPinController.clear();
      return;
    }

    if (_isPinSet && currentPin == newPin) {
      _showMessage(
        'Your new PIN must be different from your current PIN.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      late final Map<String, dynamic> response;

      if (_isPinSet) {
        response = await ApiService.changeTransactionPin(
          token: widget.token,
          currentPin: currentPin,
          newPin: newPin,
          confirmPin: confirmPin,
        );
      } else {
        response = await ApiService.setupTransactionPin(
          token: widget.token,
          pin: newPin,
          confirmPin: confirmPin,
        );
      }

      if (!mounted) return;

      if (response['success'] == false) {
        throw Exception(
          response['message'] ?? 'Unable to save your transaction PIN.',
        );
      }

      setState(() {
        _isPinSet = true;
        _isSaving = false;
      });

      _currentPinController.clear();
      _newPinController.clear();
      _confirmPinController.clear();

      _showMessage(
        response['message']?.toString() ??
            (_isPinSet
                ? 'Your transaction PIN has been saved successfully.'
                : 'Your transaction PIN has been updated successfully.'),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildPinField({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: !_isPinVisible,
          maxLength: 4,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          style: const TextStyle(
            fontSize: 22,
            letterSpacing: 12,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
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
                color: mutedColor,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFFE2E7ED)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFFE2E7ED)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: primaryColor,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isChanging = _isPinSet;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Transaction PIN',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            )
          : _errorMessage != null && !_isPinSet
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _errorMessage = null;
                            });
                            _loadPinStatus();
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                color: Colors.white,
                                size: 45,
                              ),
                              const SizedBox(height: 15),
                              Text(
                                isChanging
                                    ? 'Update your transaction PIN'
                                    : 'Secure your transactions',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Text(
                                isChanging
                                    ? 'Change your existing PIN to keep your account secure.'
                                    : 'Create a 4-digit PIN to authorize your transactions.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        if (_isLocked)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(15),
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Your transaction PIN is temporarily locked. Please try again later.',
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),

                        if (isChanging)
                          _buildPinField(
                            label: 'Current PIN',
                            hint: '••••',
                            controller: _currentPinController,
                          ),

                        if (isChanging)
                          const SizedBox(height: 20),

                        _buildPinField(
                          label: 'New PIN',
                          hint: '••••',
                          controller: _newPinController,
                        ),

                        const SizedBox(height: 20),

                        _buildPinField(
                          label: 'Confirm new PIN',
                          hint: '••••',
                          controller: _confirmPinController,
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Avoid predictable PINs such as 1111, 1234 or 4321.',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 12,
                          ),
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 15),
                          Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),
                          ),
                        ],

                        const SizedBox(height: 30),

                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _isSaving || _isLocked
                                ? null
                                : _savePin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 23,
                                    height: 23,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isChanging
                                        ? 'Update Transaction PIN'
                                        : 'Create Transaction PIN',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Center(
                          child: Text(
                            'Never share your transaction PIN with anyone.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}