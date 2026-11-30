import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;
  bool _isLoading = false;

  static const Color primaryColor = Color(0xFF071426);
  static const Color goldColor = Color(0xFFD6B36A);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color textColor = Color(0xFF17213A);
  static const Color mutedColor = Color(0xFF737D91);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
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

  String _cleanPhone(String phone) {
    return phone.trim();
  }

  String _friendlyNetworkError(Object error) {
    final message = error.toString().toLowerCase();

    if (message.contains('socketfailed') ||
        message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('errno = 7') ||
        message.contains('no address associated with hostname')) {
      return 'No internet connection. Please check your internet connection and try again.';
    }

    if (message.contains('timeout') ||
        message.contains('timed out')) {
      return 'Connection timed out. Please check your internet connection and try again.';
    }

    if (message.contains('clientexception') ||
        message.contains('connection refused')) {
      return 'Unable to connect to Novara Bank. Please check your internet connection and try again.';
    }

    return error
        .toString()
        .replaceFirst('Exception: ', '');
  }

  Future<void> _register() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      _showMessage(
        'Please accept the Terms and Conditions.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final phone = _cleanPhone(_phoneController.text);

    try {
      final response = await ApiService.register(
        fullName: name,
        email: email,
        phone: phone,
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (response['success'] != true ||
          response['requiresVerification'] != true) {
        _showMessage(
          response['message']?.toString() ??
              'Registration could not be completed.',
          isError: true,
        );
        return;
      }

      _showMessage(
        response['message']?.toString() ??
            'A verification code has been sent to your email.',
      );

      await Navigator.pushNamed(
        context,
        '/otp-verification',
        arguments: {
          'name': name,
          'email': email,
          'phone': phone,
        },
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        _friendlyNetworkError(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Image.asset(
                        'assets/images/novara_bank_logo.png',
                        width: 200,
                        height: 200,
                        fit: BoxFit.contain,
                        semanticLabel: 'Novara Bank',
                      ),
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'Create your account',
                      style: TextStyle(
                        fontSize: 29,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Banking Without Boundaries. Get started with your personal Novara account.',
                      style: TextStyle(
                        fontSize: 15,
                        color: mutedColor,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 30),

                    _buildField(
                      label: 'Full name',
                      hint: 'Enter your full name',
                      controller: _nameController,
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null ||
                            value.trim().length < 2 ||
                            value.trim().length > 150) {
                          return 'Enter a name between 2 and 150 characters';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildField(
                      label: 'Email address',
                      hint: 'you@example.com',
                      controller: _emailController,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        final email = (value ?? '').trim();

                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(email)) {
                          return 'Enter a valid email address';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildField(
                      label: 'Phone number',
                      hint: 'Enter 11-digit phone number',
                      controller: _phoneController,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      validator: (value) {
                        final phone = (value ?? '').trim();

                        if (!RegExp(r'^[0-9]{11}$').hasMatch(phone)) {
                          return 'Phone number must contain exactly 11 digits';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildField(
                      label: 'Password',
                      hint: 'Create a strong password',
                      controller: _passwordController,
                      icon: Icons.lock_outline,
                      obscureText: _obscurePassword,
                      suffix: IconButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.length < 8 ||
                            value.length > 72 ||
                            value.contains('\n')) {
                          return 'Password must be 8–72 characters';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    _buildField(
                      label: 'Confirm password',
                      hint: 'Enter your password again',
                      controller: _confirmPasswordController,
                      icon: Icons.lock_reset_outlined,
                      obscureText: _obscureConfirmPassword,
                      suffix: IconButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                setState(() {
                                  _obscureConfirmPassword =
                                      !_obscureConfirmPassword;
                                });
                              },
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: goldColor,
                      checkColor: primaryColor,
                      value: _acceptedTerms,
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _acceptedTerms = value ?? false;
                              });
                            },
                      title: const Text(
                        'I agree to the Terms and Conditions and Privacy Policy.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF566176),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              primaryColor.withValues(alpha: 0.6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: goldColor,
                                ),
                              )
                            : const Text(
                                'Create Account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    const Center(
                      child: Text(
                        'Banking Without Boundaries',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(color: mutedColor),
                          ),
                          GestureDetector(
                            onTap: _isLoading
                                ? null
                                : () {
                                    Navigator.pushReplacementNamed(
                                      context,
                                      '/login',
                                    );
                                  },
                            child: const Text(
                              'Log in',
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffix,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF25304A),
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          inputFormatters: inputFormatters,
          validator: validator,
          enabled: !_isLoading,
          autocorrect: false,
          enableSuggestions: !obscureText,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: const Color(0xFF7B879C)),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            hintStyle: const TextStyle(
              color: Color(0xFFA1A9B8),
              fontSize: 14,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE1E6EF)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE1E6EF)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: goldColor, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Colors.red,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}