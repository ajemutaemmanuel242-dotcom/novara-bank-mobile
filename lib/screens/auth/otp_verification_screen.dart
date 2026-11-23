
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_service.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  static const Color _primaryColor = Color(0xFF071426);
  static const Color _goldColor = Color(0xFFD6B36A);
  static const Color _backgroundColor = Color(0xFFF5F7FA);

  bool _isVerifying = false;
  bool _isResending = false;

  String? _email;
  Timer? _resendTimer;
  int _resendSeconds = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_email == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is Map && arguments['email'] is String) {
        _email = (arguments['email'] as String)
            .trim()
            .toLowerCase();
      }

      if (_email != null && _email!.isNotEmpty) {
        _startResendCountdown();
      }
    }
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();

    setState(() {
      _resendSeconds = 60;
    });

    _resendTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_resendSeconds <= 1) {
          timer.cancel();

          setState(() {
            _resendSeconds = 0;
          });
        } else {
          setState(() {
            _resendSeconds--;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? Colors.red.shade700 : Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _verifyCode() async {
    FocusScope.of(context).unfocus();

    if (_isVerifying || _isResending) return;

    if (_email == null || _email!.isEmpty) {
      _showMessage(
        'Your email address is missing. Please register again.',
        isError: true,
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isVerifying = true;
    });

    try {
      final response = await ApiService.verifyOtp(
        email: _email!,
        otp: _codeController.text.trim(),
      );

      if (!mounted) return;

      if (response['success'] != true) {
        throw Exception(
          response['message']?.toString() ??
              'Email verification failed.',
        );
      }

      _showMessage(
        response['message']?.toString() ??
            'Your email has been verified successfully.',
      );

      await Future.delayed(
        const Duration(milliseconds: 700),
      );

      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _resendCode() async {
    if (_isResending ||
        _isVerifying ||
        _resendSeconds > 0) {
      return;
    }

    if (_email == null || _email!.isEmpty) {
      _showMessage(
        'Your email address is missing. Please register again.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isResending = true;
    });

    try {
      final response = await ApiService.resendOtp(
        email: _email!,
      );

      if (!mounted) return;

      _codeController.clear();

      _startResendCountdown();

      _showMessage(
        response['message']?.toString() ??
            'A new verification code has been sent.',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipient =
        _email != null && _email!.isNotEmpty
            ? _email!
            : 'your email address';

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: _primaryColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 440,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Center(
                      child: Icon(
                        Icons.mark_email_read_outlined,
                        color: _goldColor,
                        size: 58,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'NOVARA BANK',
                      style: TextStyle(
                        color: _primaryColor,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Verify your email',
                      style: TextStyle(
                        color: _primaryColor,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Enter the 6-digit verification code '
                      'sent to $recipient.',
                      style: const TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      enabled:
                          !_isVerifying && !_isResending,
                      autofillHints: const [
                        AutofillHints.oneTimeCode,
                      ],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Verification code',
                        hintText: 'Enter 6-digit code',
                        counterText: '',
                        border: OutlineInputBorder(),
                        prefixIcon:
                            Icon(Icons.lock_outline),
                      ),
                      validator: (value) {
                        if (value == null ||
                            !RegExp(r'^\d{6}$')
                                .hasMatch(value)) {
                          return 'Enter the 6-digit verification code.';
                        }

                        return null;
                      },
                      onFieldSubmitted: (_) =>
                          _verifyCode(),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                        ),
                        onPressed:
                            _isVerifying || _isResending
                                ? null
                                : _verifyCode,
                        child: _isVerifying
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Verify email'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed:
                            _isVerifying ||
                                    _isResending ||
                                    _resendSeconds > 0
                                ? null
                                : _resendCode,
                        child: _isResending
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _resendSeconds > 0
                                    ? 'Resend code in ${_resendSeconds}s'
                                    : 'Resend verification code',
                                style: const TextStyle(
                                  color: _primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        'Your verification code expires '
                        'after 5 minutes.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF667085),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
