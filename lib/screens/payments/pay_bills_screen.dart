import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

// Chrome / iOS simulator: localhost | Android emulator: 10.0.2.2 | Real phone: your PC IP / live URL
const String _apiBase = 'http://192.168.1.10:5000/api';

class PayBillsScreen extends StatefulWidget {
  const PayBillsScreen({super.key});

  @override
  State<PayBillsScreen> createState() => _PayBillsScreenState();
}

class _PayBillsScreenState extends State<PayBillsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customerController = TextEditingController();
  final _amountController = TextEditingController();

  String _category = 'Electricity';
  String _provider = 'IKEDC';
  bool _loading = false;

  // Taken from the route arguments sent by the Home screen.
  String? _token;
  bool _argumentsRead = false;

  // App category name -> the id the backend expects.
  static const Map<String, String> _billTypes = {
    'Electricity': 'electricity',
    'TV Subscription': 'cable_tv',
    'Internet': 'internet',
    'Water': 'water',
  };

  final Map<String, List<String>> providers = {
    'Electricity': [
      'IKEDC',
      'EKEDC',
      'AEDC',
      'IBEDC',
      'BEDC',
      'PHED',
      'KEDCO',
      'JED',
      'EEDC',
      'KAEDCO',
      'YEDC',
    ],
    'TV Subscription': ['DStv', 'GOtv', 'Startimes'],
    'Internet': ['Spectranet', 'Smile'],
    'Water': ['Water Corporation'],
  };

  // -------------------------------------------------------------------------
  // Customer number rules for each category. The field stops accepting
  // characters once the maximum is reached.
  //
  // Meter numbers are usually 11 digits (some are 13), and smartcard / IUC
  // numbers are 10 or 11 digits. Change the numbers below if a provider you
  // support uses a different length. Keep them in step with the backend rules
  // in billsController.js.
  // -------------------------------------------------------------------------
  int get _minLength {
    switch (_category) {
      case 'Electricity':
        return 10;
      case 'TV Subscription':
        return 10;
      default:
        return 4;
    }
  }

  int get _maxLength {
    switch (_category) {
      case 'Electricity':
        return 13;
      case 'TV Subscription':
        return 11;
      default:
        return 20;
    }
  }

  // Electricity and TV numbers are digits only.
  bool get _digitsOnly =>
      _category == 'Electricity' || _category == 'TV Subscription';

  String get _customerLabel {
    switch (_category) {
      case 'Electricity':
        return 'Meter number';
      case 'TV Subscription':
        return 'Smartcard / IUC number';
      case 'Internet':
        return 'Account / customer number';
      default:
        return 'Customer number';
    }
  }

  String get _lengthMessage {
    if (!_digitsOnly) return 'Enter a valid customer number';

    final range = _minLength == _maxLength
        ? '$_minLength'
        : '$_minLength to $_maxLength';

    return '$_customerLabel must be $range digits';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_argumentsRead) return;
    _argumentsRead = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final token = arguments['token'];

      if (token is String && token.trim().isNotEmpty) {
        _token = token.trim();
      }
    }
  }

  @override
  void dispose() {
    _customerController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _changeCategory(String category) {
    if (category == _category) return;

    setState(() {
      _category = category;
      _provider = providers[category]!.first;
    });

    // The length rules differ between categories, so start the field fresh.
    _customerController.clear();
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return {'success': false, 'message': 'Unexpected server response'};
    }
  }

  void _showResult({
    required String title,
    required String message,
    required bool success,
  }) {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          success ? Icons.check_circle_outline : Icons.info_outline,
          color: success ? Colors.green : Colors.orange.shade800,
          size: 48,
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  // Review step: show the details before anything is sent.
  void _onContinue() {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final category = _category;
    final provider = _provider;
    final customer = _customerController.text.trim();
    final amount = _amountController.text.trim();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm bill payment'),
        content: Text(
          'Category: $category\n'
          'Provider: $provider\n'
          'Customer/Meter number: $customer\n'
          'Amount: ₦$amount\n\n'
          'The amount will be taken from your Novara balance. '
          'You will be asked for your transaction PIN next.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);

              final pin = await _askTransactionPin(context);

              if (pin == null || !mounted) return;

              _payBill(
                category: category,
                provider: provider,
                customer: customer,
                amount: amount,
                pin: pin,
              );
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  // Sends the request to POST /api/bills/pay and shows the server's answer.
  Future<void> _payBill({
    required String category,
    required String provider,
    required String customer,
    required String amount,
    required String pin,
  }) async {
    if (_token == null) {
      _showResult(
        title: 'Please log in again',
        message: 'Your login session is missing.',
        success: false,
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final response = await http.post(
        Uri.parse('$_apiBase/bills/pay'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'billType': _billTypes[category],
          'provider': provider,
          'customerNumber': customer,
          'amount': amount,
          'pin': pin,
        }),
      );
      final body = _decode(response);

      if (body['success'] == true) {
        final reference = body['payment']?['reference'];
        final token = body['token'];
        final customerName = body['customerName'];
        final processing = body['status'] == 'processing';

        _showResult(
          title: processing ? 'Payment processing' : 'Payment successful',
          message: (body['message']?.toString() ??
                  'Your bill payment was received.') +
              (customerName != null ? '\n\nCustomer: $customerName' : '') +
              (token != null ? '\n\nToken: $token' : '') +
              (reference != null ? '\n\nReference: $reference' : ''),
          success: true,
        );

        if (mounted) {
          _customerController.clear();
          _amountController.clear();
        }
      } else {
        // Includes wrong PIN, low balance and "provider not available" answers.
        _showResult(
          title: 'Payment not completed',
          message: body['message']?.toString() ?? 'Bill payment failed.',
          success: false,
        );
      }
    } catch (_) {
      _showResult(
        title: 'Connection problem',
        message: 'Could not reach the server. Check your connection and try again.',
        success: false,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF145C42);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      appBar: AppBar(
        title: const Text(
          'Pay Bills',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF18352A),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                    SizedBox(height: 18),
                    Text(
                      'Bills, handled simply.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Choose a service and enter your payment details.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                'Choose a bill category',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              GridView(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisExtent: 104,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _categoryCard(
                    'Electricity',
                    Icons.bolt,
                    _category == 'Electricity',
                    () => _changeCategory('Electricity'),
                  ),
                  _categoryCard(
                    'TV Subscription',
                    Icons.live_tv_outlined,
                    _category == 'TV Subscription',
                    () => _changeCategory('TV Subscription'),
                  ),
                  _categoryCard(
                    'Internet',
                    Icons.wifi,
                    _category == 'Internet',
                    () => _changeCategory('Internet'),
                  ),
                  _categoryCard(
                    'Water',
                    Icons.water_drop_outlined,
                    _category == 'Water',
                    () => _changeCategory('Water'),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const Text(
                'Payment details',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Form(
                key: _formKey,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Service provider',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        key: ValueKey(_category),
                        initialValue: _provider,
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: providers[_category]!
                            .map(
                              (provider) => DropdownMenuItem(
                                value: provider,
                                child: Text(provider),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _provider = value);
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _customerLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _customerController,
                        keyboardType: _digitsOnly
                            ? TextInputType.number
                            : TextInputType.text,
                        // Digits only for meter and smartcard numbers.
                        inputFormatters: _digitsOnly
                            ? [FilteringTextInputFormatter.digitsOnly]
                            : null,
                        // Stops accepting characters at the maximum and shows
                        // a live counter such as 7/13.
                        maxLength: _maxLength,
                        decoration: InputDecoration(
                          hintText: 'Enter ${_customerLabel.toLowerCase()}',
                          prefixIcon: const Icon(Icons.numbers),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';

                          if (text.isEmpty) {
                            return 'Enter your ${_customerLabel.toLowerCase()}';
                          }
                          if (text.length < _minLength ||
                              text.length > _maxLength) {
                            return _lengthMessage;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Amount (NGN)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          hintText: 'e.g. 5000',
                          prefixText: '₦ ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        // Same rule as the backend: up to two decimal places.
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          final amount = double.tryParse(text);

                          if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
                              amount == null ||
                              amount <= 0) {
                            return 'Enter a valid amount';
                          }
                          if (amount > 10000000) {
                            return 'Amount is too large';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _onContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.grey.shade400,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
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
                                  'Continue to Payment',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Secure bill management • Novara Bank',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryCard(
    String title,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE4F2EB) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? const Color(0xFF145C42)
                : const Color(0xFFE6EBE8),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF145C42), size: 26),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ---------------------------------------------------------------------------
// Transaction PIN prompt. Returns the PIN the customer typed, or null if they
// cancelled.
// ---------------------------------------------------------------------------
Future<String?> _askTransactionPin(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PinDialog(),
  );
}

class _PinDialog extends StatefulWidget {
  const _PinDialog();

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _controller.text.trim();

    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _error = 'Enter your 4 to 6 digit PIN');
      return;
    }

    Navigator.pop(context, pin);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter transaction PIN'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          counterText: '',
          hintText: '••••',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}