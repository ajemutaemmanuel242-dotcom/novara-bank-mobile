import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const String _apiBase = 'http://localhost:5000/api';

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  String _network = 'MTN';
  String _category = 'All';
  String? _selectedPlan;

  bool _isProcessing = false;
  bool _loadingPlans = false;

  List<Map<String, dynamic>> _planList = [];

  String? _plansError;
  String? _token;

  bool _argumentsRead = false;
  int _requestVersion = 0;

  final Map<String, Color> _networkColors = {
    'MTN': const Color(0xFFFFC928),
    'Airtel': const Color(0xFFE53935),
    'Glo': const Color(0xFF159447),
    '9mobile': const Color(0xFF008C72),
  };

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

    _loadPlans();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final found = _planList
        .map((plan) => plan['category'])
        .where((category) => category != null)
        .map((category) => category.toString())
        .toSet()
        .toList();

    found.sort();

    return ['All', ...found];
  }

  List<Map<String, dynamic>> get _currentPlans {
    if (_category == 'All') {
      return _planList;
    }

    return _planList
        .where((plan) => plan['category']?.toString() == _category)
        .toList();
  }

  String _planKey(Map<String, dynamic> plan) {
    return plan['itemCode'].toString();
  }

  // Removes a price embedded inside the plan name.
  // This prevents the same amount appearing twice on a card.
  String _displayPlanName(Map<String, dynamic> plan) {
    String name = plan['name'].toString();

    final pricePattern = RegExp(
      r'(?:â‚¦|NGN)\s*[\d,]+(?:\.\d{1,2})?',
      caseSensitive: false,
    );

    name = name.replaceAll(pricePattern, '');

    final amount = plan['amount']?.toString() ?? '';

    if (amount.isNotEmpty) {
      final numericAmount = double.tryParse(
        amount.replaceAll(',', ''),
      );

      if (numericAmount != null) {
        final amountText = numericAmount == numericAmount.roundToDouble()
            ? numericAmount.toInt().toString()
            : numericAmount.toString();

        final exactAmountPattern = RegExp(
          r'(?<!\d)' +
              RegExp.escape(amountText) +
              r'(?:\.0+)?(?!\d)',
        );

        name = name.replaceAll(exactAmountPattern, '');
      }
    }

    name = name
        .replaceAll(RegExp(r'\(\s*\)'), '')
        .replaceAll(RegExp(r'[-â€“|â€¢]\s*$'), '')
        .replaceAll(RegExp(r'^\s*[-â€“|â€¢]\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return name.isEmpty ? 'Data Bundle' : name;
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return {
        'success': false,
        'message': 'Unexpected server response.',
      };
    }
  }

  Future<void> _loadPlans() async {
    final requestedNetwork = _network;
    final requestVersion = ++_requestVersion;

    setState(() {
      _loadingPlans = true;
      _plansError = null;
      _planList = [];
      _selectedPlan = null;
      _category = 'All';
    });

    try {
      final uri = Uri.parse('$_apiBase/data/plans').replace(
        queryParameters: {
          'network': requestedNetwork,
        },
      );

      final response = await http.get(uri);
      final body = _decode(response);

      if (response.statusCode != 200 || body['success'] != true) {
        throw Exception(
          body['message'] ?? 'Could not load data bundles.',
        );
      }

      if (body['plans'] is! List) {
        throw Exception('Invalid data plans response from server.');
      }

      final receivedPlans = (body['plans'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((plan) {
            return plan['itemCode'] != null &&
                plan['amount'] != null &&
                plan['name'] != null;
          })
          .toList();

      final uniquePlans = <String, Map<String, dynamic>>{};

      for (final plan in receivedPlans) {
        uniquePlans.putIfAbsent(
          plan['itemCode'].toString(),
          () => plan,
        );
      }

      final plans = uniquePlans.values.toList();

      if (!mounted ||
          requestVersion != _requestVersion ||
          requestedNetwork != _network) {
        return;
      }

      setState(() {
        _planList = plans;
      });
    } catch (error) {
      if (!mounted ||
          requestVersion != _requestVersion ||
          requestedNetwork != _network) {
        return;
      }

      setState(() {
        _plansError = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted && requestVersion == _requestVersion) {
        setState(() {
          _loadingPlans = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _purchase({
    required String network,
    required String phone,
    required String itemCode,
    required String pin,
    required String bundleName,
    required String amount,
  }) async {
    if (_token == null) {
      _showMessage(
        'Your login session is missing. Please log in again.',
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final response = await http.post(
        Uri.parse('$_apiBase/data/purchase'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'network': network,
          'phoneNumber': phone,
          'itemCode': itemCode,
          'pin': pin,
        }),
      );

      final body = _decode(response);

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          body['success'] != true) {
        throw Exception(
          body['message'] ?? 'Data purchase failed.',
        );
      }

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
                    'Transaction Successful',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your data request was submitted successfully.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _dataDetailRow('Network', network),
                  _dataDetailRow('Phone number', phone),
                  _dataDetailRow('Bundle', bundleName),
                  _dataDetailRow('Amount', '?$amount'),
                  _dataDetailRow('Status', 'Successful'),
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

      if (mounted) {
        _phoneController.clear();

        setState(() {
          _selectedPlan = null;
        });
      }
    } catch (error) {
      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Widget _dataDetailRow(String label, String value) {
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

  void _onContinue() {
    FocusScope.of(context).unfocus();

    if (_isProcessing) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedPlan == null) {
      _showMessage('Please select a data bundle.');
      return;
    }

    final matchingPlans = _currentPlans.where(
      (plan) => _planKey(plan) == _selectedPlan,
    );

    if (matchingPlans.isEmpty) {
      _showMessage('Please select a valid data bundle.');
      return;
    }

    final plan = matchingPlans.first;

    final network = _network;
    final phone = _phoneController.text.trim();
    final bundleName = _displayPlanName(plan);
    final amount = plan['amount'].toString();

    final validity = plan['validity'];

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm data purchase'),
          content: Text(
            'Network: $network\n'
            'Phone: $phone\n'
            'Bundle: ${_displayPlanName(plan)}\n'
            '${validity != null ? 'Validity: $validity\n' : ''}'
            'Amount: â‚¦${plan['amount']}\n\n'
            'The amount will be taken from your Novara balance. '
            'You will be asked for your transaction PIN next.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                final pin = await _askTransactionPin(context);

                if (pin == null || !mounted) return;

                await _purchase(
                  network: network,
                  phone: phone,
                  itemCode: plan['itemCode'].toString(),
                  pin: pin,
                  bundleName: bundleName,
                  amount: amount,
                );
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNetworkSelector() {
    return Row(
      children: _networkColors.entries.map((entry) {
        final selected = _network == entry.key;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              if (_network == entry.key) return;

              setState(() {
                _network = entry.key;
              });

              _loadPlans();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 7),
              padding: const EdgeInsets.symmetric(
                vertical: 11,
                horizontal: 3,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? entry.value.withValues(alpha: 0.15)
                    : Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: selected
                      ? entry.value
                      : const Color(0xFFE4E8F0),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: entry.value,
                    child: Text(
                      entry.key == '9mobile' ? '9' : entry.key[0],
                      style: TextStyle(
                        color: entry.key == 'MTN'
                            ? Colors.black
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPlanGrid(Color networkColor) {
    if (_loadingPlans) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 35),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_plansError != null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 35,
            ),
            const SizedBox(height: 10),
            Text(
              _plansError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF7A8292),
              ),
            ),
            TextButton(
              onPressed: _loadPlans,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (_currentPlans.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 25),
        child: Center(
          child: Text(
            'No bundles available for this selection.',
            style: TextStyle(
              color: Color(0xFF7A8292),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 760
            ? 4
            : constraints.maxWidth >= 520
                ? 3
                : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _currentPlans.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, index) {
            final plan = _currentPlans[index];
            final selected = _selectedPlan == _planKey(plan);

            final iconColor =
                networkColor == const Color(0xFFFFC928)
                    ? Colors.orange.shade800
                    : networkColor;

            final validity = plan['validity']?.toString() ?? '';

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  setState(() {
                    _selectedPlan = _planKey(plan);
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selected
                        ? networkColor.withValues(alpha: 0.10)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected
                          ? networkColor
                          : const Color(0xFFE6EAF1),
                      width: selected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: selected ? 0.07 : 0.035,
                        ),
                        blurRadius: selected ? 12 : 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            height: 34,
                            width: 34,
                            decoration: BoxDecoration(
                              color: networkColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              Icons.wifi_rounded,
                              color: iconColor,
                              size: 20,
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle_rounded,
                              color: iconColor,
                              size: 22,
                            )
                          else
                            const Icon(
                              Icons.circle_outlined,
                              color: Color(0xFFD8DEE9),
                              size: 21,
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        _displayPlanName(plan),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF172033),
                        ),
                      ),
                      const SizedBox(height: 7),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '\u20A6${plan['amount']}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF244A9B),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        selected ? 'Selected' : validity,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? const Color(0xFF244A9B)
                              : const Color(0xFF7A8292),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    final networkColor = _networkColors[_network]!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Data Bundles',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172033),
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF1D3269),
                      Color(0xFF4569B4),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.wifi_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    SizedBox(height: 11),
                    Text(
                      'Find your perfect data plan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Choose a network, select a bundle and stay connected.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 23),

              const Text(
                'Mobile network',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 11),

              _buildNetworkSelector(),

              const SizedBox(height: 23),

              const Text(
                'Phone number',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 11),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  hintText: '08012345678',
                  counterText: '',
                  prefixIcon: const Icon(
                    Icons.phone_android,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                validator: (value) {
                  if (value == null ||
                      !RegExp(r'^0[789]\d{9}$')
                          .hasMatch(value.trim())) {
                    return 'Enter a valid 11-digit Nigerian phone number';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 23),

              const Text(
                'Choose duration',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 11),

              Wrap(
                spacing: 9,
                runSpacing: 8,
                children: _categories.map((category) {
                  return ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    selectedColor:
                        networkColor.withValues(alpha: 0.25),
                    onSelected: (_) {
                      setState(() {
                        _category = category;
                        _selectedPlan = null;
                      });
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 19),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Available bundles',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _network,
                    style: TextStyle(
                      color: networkColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 11),

              _buildPlanGrid(networkColor),

              const SizedBox(height: 24),

              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _onContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF244A9B),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 16),

              const Center(
                child: Text(
                  'Bundles and prices are set by the provider.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF7A8292),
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

// ============================================================
// TRANSACTION PIN PROMPT
// ============================================================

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
      setState(() {
        _error = 'Enter your 4 to 6 digit PIN';
      });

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
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          counterText: '',
          hintText: 'â€¢â€¢â€¢â€¢',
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
