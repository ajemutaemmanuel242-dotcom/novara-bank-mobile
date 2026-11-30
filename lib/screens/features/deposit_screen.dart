import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'pin_dialog.dart';

// Chrome / iOS simulator: localhost
// Android emulator: 10.0.2.2
// Real phone: your PC IP / live URL
const String _apiBase = 'https://novara-bank-backend.onrender.com/api';

class DepositScreen extends StatefulWidget {
  const DepositScreen({super.key});

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  static const Color navy = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FA);

  static const Map<String, String> _methods = {
    'card': 'Card',
    'bank_transfer': 'Bank transfer',
    'ussd': 'USSD',
  };

  // Taken from the route arguments sent by the Home screen.
  String? _token;
  dynamic _accountId;
  bool _argumentsRead = false;

  String _method = 'card';
  bool _loading = false;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_argumentsRead) return;
    _argumentsRead = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final token = arguments['token'];
      final account = arguments['account'];

      if (token is String && token.trim().isNotEmpty) {
        _token = token.trim();
      }

      if (account is Map) {
        _accountId = account['id'];
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _clean(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return {
        'success': false,
        'message': 'Unexpected server response',
      };
    }
  }

  // -------------------------------------------------------------
  // SUBMIT DEPOSIT
  // -------------------------------------------------------------

  Future<void> _submit() async {
    if (_loading) return;

    if (_token == null || _accountId == null) {
      _snack('Your login session is missing. Please log in again.');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    String? pin;

    try {
      // Ask for PIN before starting the deposit request.
      // The dialog lives in pin_dialog.dart and cleans up after itself.
      pin = await showTransactionPinDialog(context);
    } catch (error) {
      _snack('Unable to open PIN confirmation. Please try again.');
      return;
    }

    // Customer cancelled the PIN dialog.
    if (pin == null || !mounted) return;

    setState(() => _loading = true);

    try {
      // 1. Submit the deposit request for administrator approval.
      final response = await http.post(
        Uri.parse('$_apiBase/deposits/request'),
        headers: _headers,
        body: jsonEncode({
          'accountId': _accountId,
          'amount': _amountController.text.trim(),
          'paymentMethod': _method,
          'pin': pin,
          // On Flutter web, tell the backend where this app is running.
          if (kIsWeb) 'returnUrl': Uri.base.origin,
        }),
      );

      final body = _decode(response);

      if (body['success'] != true) {
        throw Exception(
          body['message'] ?? 'Could not start deposit',
        );
      }

      final deposit = body['deposit'];

      if (deposit is! Map || deposit['id'] == null) {
        throw Exception('Invalid deposit information received.');
      }

      final depositId = deposit['id'];
      final depositReference =
          (deposit['reference'] ?? deposit['id']).toString();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6F5EC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Color(0xFF16834A),
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Deposit Request Successful',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your deposit request has been submitted successfully. '
                    'Administrator approval and payment confirmation are still required.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _depositDetailRow(
                    'Amount',
                    '₦${_amountController.text.trim()}',
                  ),
                  _depositDetailRow(
                    'Payment method',
                    _methods[_method] ?? _method,
                  ),
                  _depositDetailRow('Reference', depositReference),
                  _depositDetailRow('Status', 'Successful'),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                      },
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (!mounted) return;

      var paymentLink = body['paymentLink'] as String?;

      if (paymentLink == null || paymentLink.isEmpty) {
        _snack('Deposit request submitted. Waiting for administrator approval.');
        final approvedDeposit = await _waitForCheckout(depositId);

        if (!mounted) return;
        if (approvedDeposit == null) {
          _snack('Your deposit is still awaiting approval. We will notify you when it is ready.');
          return;
        }

        if (approvedDeposit['approval_status'] == 'rejected') {
          _snack('Your deposit request was declined.');
          return;
        }

        if (approvedDeposit['status'] == 'successful') {
          _snack('Deposit successful');
          Navigator.pop(context, true);
          return;
        }

        paymentLink = approvedDeposit['payment_link'] as String?;
      }

      if (paymentLink == null || paymentLink.isEmpty) {
        _snack('Your deposit was approved but payment checkout is not ready yet. Check your deposits shortly.');
        return;
      }

      // 2. Open Flutterwave only after the backend has approved the request.
      final opened = await launchUrl(
        Uri.parse(paymentLink),
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        throw Exception('Could not open the payment page');
      }

      _snack('Complete the payment, then return to the app.');

      // 3. Wait for the backend to confirm the payment.
      final status = await _waitForFinalStatus(depositId);

      if (!mounted) return;

      if (status == 'successful') {
        _snack('Deposit successful');

        if (mounted) {
          Navigator.pop(context, true);
        }
      } else if (status == 'failed') {
        _snack('Deposit failed or was cancelled.');
      } else if (status == 'rejected') {
        _snack('Your deposit request was declined.');
      } else {
        _snack(
          'Still waiting for payment confirmation. Check your deposits shortly.',
        );
      }
    } catch (error) {
      _snack(_clean(error));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _depositDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Future<Map<String, dynamic>?> _waitForCheckout(dynamic depositId) async {
    for (var i = 0; i < 45; i++) {
      await Future.delayed(const Duration(seconds: 4));

      if (!mounted) return null;

      try {
        final response = await http.get(
          Uri.parse('$_apiBase/deposits/$depositId'),
          headers: _headers,
        );
        final body = _decode(response);
        final deposit = body['deposit'];
        if (body['success'] == true && deposit is Map) {
          final details = Map<String, dynamic>.from(deposit);
          if (details['approval_status'] == 'rejected' ||
              details['status'] == 'successful' ||
              (details['payment_link'] is String &&
                  (details['payment_link'] as String).isNotEmpty)) {
            return details;
          }
        }
      } catch (_) {
        // Continue polling while the request is pending.
      }
    }

    return null;
  }

  // Checks every 4 seconds, up to about 3 minutes.
  Future<String> _waitForFinalStatus(dynamic depositId) async {
    for (var i = 0; i < 45; i++) {
      await Future.delayed(const Duration(seconds: 4));

      if (!mounted) return 'pending';

      try {
        final response = await http.get(
          Uri.parse('$_apiBase/deposits/$depositId'),
          headers: _headers,
        );

        final body = _decode(response);

        if (body['success'] == true) {
          final deposit = body['deposit'];

          if (deposit is Map && deposit['status'] is String) {
            if (deposit['approval_status'] == 'rejected') {
              return 'rejected';
            }
            final status = deposit['status'] as String;

            if (status != 'pending') {
              return status;
            }
          }
        }
      } catch (_) {
        // Retry until the polling limit is reached.
      }
    }

    return 'pending';
  }

  // -------------------------------------------------------------
  // SCREEN UI
  // -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Add Money',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: navy,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.add_card_rounded,
                      color: gold,
                      size: 38,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Fund your Novara account',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Enter an amount and choose how you want to pay.',
                      style: TextStyle(
                        color: Color(0xFFD7DEE8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _label('Deposit Amount'),

              const SizedBox(height: 10),

              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _inputDecoration(
                  label: 'Enter amount',
                  prefix: 'â‚¦ ',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  final amount = double.tryParse(text);

                  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
                      amount == null ||
                      amount <= 0) {
                    return 'Enter a valid amount greater than zero';
                  }

                  if (amount > 100000000) {
                    return 'Amount is too large';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 22),

              _label('Payment Method'),

              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _method,
                decoration: _inputDecoration(
                  label: 'Select method',
                  prefix: null,
                ),
                items: _methods.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: _loading
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _method = value);
                        }
                      },
              ),

              const SizedBox(height: 22),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5DE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFF8A6A2F),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'You will be taken to a secure Flutterwave page to pay. '
                        'Come back to the app afterwards; your balance updates '
                        'once the payment is confirmed.',
                        style: TextStyle(
                          color: Color(0xFF6E572B),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE2E7EF),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      color: gold,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your four-digit Transaction PIN is required to submit this request. Checkout opens after administrator approval.',
                        style: TextStyle(
                          color: Color(0xFF687386),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Continue to payment',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: navy,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String? prefix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixText: prefix,
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Color(0xFFE2E7EF),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: gold,
          width: 1.5,
        ),
      ),
    );
  }
}
