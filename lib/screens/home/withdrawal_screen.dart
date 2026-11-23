import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// Chrome / iOS simulator: localhost
// Android emulator: 10.0.2.2
// Real phone: your PC IP / live URL
const String _apiBase = 'http://localhost:5000/api';

class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _accountController = TextEditingController();

  static const Color navy = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FA);

  String? _token;
  dynamic _accountId;
  bool _argumentsRead = false;

  List<Map<String, dynamic>> _banks = [];

  String? _bankCode;
  String? _bankName;
  String? _accountName;

  bool _loading = false;
  bool _banksLoading = false;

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

    if (_token != null) {
      _loadBanks();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _accountController.dispose();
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

  // ---------------- LOAD BANKS ----------------

  Future<void> _loadBanks() async {
    if (_token == null) return;

    setState(() => _banksLoading = true);

    try {
      final response = await http.get(
        Uri.parse('$_apiBase/transfers/banks'),
        headers: _headers,
      );

      final body = _decode(response);

      if (body['success'] != true) {
        throw Exception(body['message'] ?? 'Could not load banks');
      }

      final banks = List<Map<String, dynamic>>.from(
        body['data'],
      );

      if (mounted) {
        setState(() {
          _banks = banks;
        });
      }
    } catch (error) {
      _snack(_clean(error));
    } finally {
      if (mounted) {
        setState(() => _banksLoading = false);
      }
    }
  }

  // ---------------- SEARCH AND SELECT BANK ----------------

  Future<void> _chooseBank() async {
    if (_banks.isEmpty) {
      if (!_banksLoading) {
        await _loadBanks();
      }

      if (_banks.isEmpty) {
        _snack('No banks available. Please try again.');
        return;
      }
    }

    if (!mounted) return;

    final searchController = TextEditingController();

    final selectedBank = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final query = searchController.text.trim().toLowerCase();

            final filteredBanks = _banks.where((bank) {
              final name =
                  bank['name']?.toString().toLowerCase() ?? '';

              return name.contains(query);
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 14),
                    Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance,
                            color: navy,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Select destination bank',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      child: TextField(
                        controller: searchController,
                        autofocus: true,
                        onChanged: (_) {
                          setModalState(() {});
                        },
                        decoration: InputDecoration(
                          hintText: 'Search bank name...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    searchController.clear();
                                    setModalState(() {});
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filteredBanks.isEmpty
                          ? const Center(
                              child: Text(
                                'No matching bank found',
                                style: TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filteredBanks.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final bank = filteredBanks[index];

                                final code = bank['code'].toString();

                                final isSelected = code == _bankCode;

                                return ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: background,
                                    child: Icon(
                                      Icons.account_balance,
                                      color: navy,
                                      size: 20,
                                    ),
                                  ),
                                  title: Text(
                                    bank['name'].toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  trailing: isSelected
                                      ? const Icon(
                                          Icons.check_circle,
                                          color: Colors.green,
                                        )
                                      : const Icon(
                                          Icons.chevron_right,
                                          color: Colors.grey,
                                        ),
                                  onTap: () {
                                    Navigator.pop(
                                      sheetContext,
                                      bank,
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    searchController.dispose();

    if (!mounted || selectedBank == null) return;

    setState(() {
      _bankCode = selectedBank['code'].toString();
      _bankName = selectedBank['name'].toString();
      _accountName = null;
    });

    if (_accountController.text.trim().length == 10) {
      _verifyAccount();
    }
  }

  // ---------------- VERIFY BANK ACCOUNT ----------------

  Future<void> _verifyAccount() async {
    final accountNumber = _accountController.text.trim();

    if (_bankCode == null || accountNumber.length != 10) {
      return;
    }

    final bankCodeAtStart = _bankCode;

    setState(() {
      _loading = true;
      _accountName = null;
    });

    try {
      final response = await http.post(
        Uri.parse('$_apiBase/transfers/resolve-account'),
        headers: _headers,
        body: jsonEncode({
          'account_number': accountNumber,
          'account_bank': bankCodeAtStart,
        }),
      );

      final body = _decode(response);

      if (body['success'] != true) {
        throw Exception(
          body['message'] ?? 'Could not verify account',
        );
      }

      if (mounted &&
          accountNumber == _accountController.text.trim() &&
          bankCodeAtStart == _bankCode) {
        setState(() {
          _accountName = body['data']['account_name'] as String;
        });
      }
    } catch (error) {
      _snack(_clean(error));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ---------------- CONFIRM WITH PIN ----------------

  Future<String?> _confirmWithPin(String amountText) {
    final pinController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Confirm Withdrawal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Amount: ₦$amountText\n'
                'Bank: $_bankName\n'
                'Account: ${_accountController.text}\n'
                'Name: $_accountName',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: pinController,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Transaction PIN',
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: navy,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, pinController.text);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    ).whenComplete(pinController.dispose);
  }

  // ---------------- SUBMIT WITHDRAWAL ----------------

  Future<void> _submit() async {
    if (_token == null || _accountId == null) {
      _snack(
        'Your login session is missing. Please log in again.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_bankCode == null || _bankName == null) {
      _snack('Please select the destination bank');
      return;
    }

    if (_accountName == null) {
      _snack('Please wait for the account name to be verified');
      return;
    }

    final amountText = _amountController.text.trim();

    final pin = await _confirmWithPin(amountText);

    if (pin == null || pin.isEmpty) return;

    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      _snack('Enter your four-digit transaction PIN');
      return;
    }

    if (!mounted) return;

    setState(() => _loading = true);

    try {
      final response = await http.post(
        Uri.parse('$_apiBase/withdrawals/request'),
        headers: _headers,
        body: jsonEncode({
          'accountId': _accountId,
          'amount': amountText,
          'bankName': _bankName,
          'bankCode': _bankCode,
          'recipientAccountNumber': _accountController.text.trim(),
          'recipientAccountName': _accountName,
          'description': 'Withdrawal',
          'pin': pin,
        }),
      );

      final body = _decode(response);

      if (body['success'] != true) {
        throw Exception(body['message'] ?? 'Withdrawal failed');
      }

      _snack('Processing withdrawal...');

      final withdrawalId = body['withdrawal']['id'];

      final status = await _waitForFinalStatus(withdrawalId);

      if (status == 'successful') {
        _snack('Withdrawal successful');

        if (mounted) {
          Navigator.pop(context, true);
        }
      } else if (status == 'failed') {
        _snack(
          'Withdrawal failed. Your money has been returned.',
        );
      } else if (status == 'awaiting_approval') {
        _snack(
          'Withdrawal request is awaiting administrator approval.',
        );
      } else if (status == 'needs_review') {
        _snack(
          'Your withdrawal needs review. Please check your transactions or contact support.',
        );
      } else if (status == 'processing') {
        _snack(
          'Withdrawal approved and processing. Check your transactions for updates.',
        );
      } else {
        _snack(
          'Withdrawal is still processing. Check your transactions shortly.',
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

  // ---------------- CHECK WITHDRAWAL STATUS ----------------

  Future<String> _waitForFinalStatus(dynamic withdrawalId) async {
    var observedStatus = 'pending';

    for (var i = 0; i < 10; i++) {
      await Future.delayed(const Duration(seconds: 3));

      if (!mounted) return 'pending';

      try {
        final response = await http.get(
          Uri.parse('$_apiBase/withdrawals/$withdrawalId'),
          headers: _headers,
        );

        final body = _decode(response);

        if (body['success'] == true) {
          final withdrawal = body['withdrawal'];
          if (withdrawal is Map) {
            observedStatus = _statusForWithdrawal(
              Map<String, dynamic>.from(withdrawal),
            );
            if (observedStatus != 'pending' &&
                observedStatus != 'awaiting_approval') {
              return observedStatus;
            }
          }
        }
      } catch (_) {
        // Try again.
      }
    }

    return observedStatus;
  }

  String _statusForWithdrawal(Map<String, dynamic> withdrawal) {
    final status = (withdrawal['status'] ?? 'pending').toString().toLowerCase();
    final approvalStatus =
        (withdrawal['approval_status'] ?? '').toString().toLowerCase();
    final providerState =
        (withdrawal['provider_state'] ?? '').toString().toLowerCase();

    if (approvalStatus == 'rejected' || status == 'failed' || providerState == 'failed') {
      return 'failed';
    }
    if (status == 'successful' || providerState == 'completed') {
      return 'successful';
    }
    if (providerState == 'needs_review') return 'needs_review';
    if (approvalStatus == 'approved') return 'processing';
    if (approvalStatus == 'pending') return 'awaiting_approval';
    return status;
  }

  // ---------------- SCREEN ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Withdraw Money',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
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
                      Icons.account_balance_rounded,
                      color: gold,
                      size: 38,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Withdraw from Novara',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Enter your destination bank details and amount.',
                      style: TextStyle(
                        color: Color(0xFFD7DEE8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _label('Withdrawal Amount'),

              const SizedBox(height: 10),

              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _inputDecoration(
                  label: 'Enter amount',
                  prefix: '₦ ',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  final amount = double.tryParse(text);

                  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
                      amount == null ||
                      amount <= 0) {
                    return 'Enter a valid amount greater than zero';
                  }

                  if (amount > 1000000000) {
                    return 'Amount is too large';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 22),

              _label('Destination Bank'),

              const SizedBox(height: 10),

              InkWell(
                onTap: _loading ? null : _chooseBank,
                borderRadius: BorderRadius.circular(15),
                child: InputDecorator(
                  decoration: _inputDecoration(
                    label: 'Select bank',
                    prefix: null,
                  ).copyWith(
                    suffixIcon: const Icon(
                      Icons.search,
                      color: navy,
                    ),
                  ),
                  child: Text(
                    _bankName ??
                        (_banksLoading
                            ? 'Loading banks...'
                            : 'Search and select a bank'),
                    style: TextStyle(
                      color: _bankName == null
                          ? Colors.grey
                          : Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),

              if (_banks.isEmpty && !_banksLoading)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _loading ? null : _loadBanks,
                    child: const Text('Reload banks'),
                  ),
                ),

              const SizedBox(height: 22),

              _label('Destination Account Number'),

              const SizedBox(height: 10),

              TextFormField(
                controller: _accountController,
                keyboardType: TextInputType.number,
                maxLength: 10,
                decoration: _inputDecoration(
                  label: 'Enter 10-digit account number',
                  prefix: null,
                ),
                validator: (value) {
                  final accountNumber = value?.trim() ?? '';

                  if (!RegExp(r'^\d{10}$').hasMatch(accountNumber)) {
                    return 'Enter a valid 10-digit account number';
                  }

                  return null;
                },
                onChanged: (value) {
                  setState(() {
                    _accountName = null;
                  });

                  if (value.length == 10) {
                    _verifyAccount();
                  }
                },
              ),

              if (_accountName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _accountName!,
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 15),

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
                        'Check the account name above before you continue. '
                        'Withdrawals cannot be cancelled once submitted. '
                        'If a payout fails, your money is returned automatically.',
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
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Continue',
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

  // ---------------- REUSABLE DESIGN ----------------

  Widget _label(String text) {
    return const SizedBox.shrink().key == null
        ? Text(
            text,
            style: const TextStyle(
              color: navy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          )
        : const SizedBox.shrink();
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