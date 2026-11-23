import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// Chrome / iOS simulator: localhost
// Android emulator: 10.0.2.2
// Real phone: your PC IP / live URL
const String baseUrl = 'http://localhost:5000/api/transfers';
const String apiRoot = 'http://localhost:5000/api';

enum TransferMode { novara, local }

class TransferService {
  final String authToken;

  TransferService(this.authToken);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      };

  Map<String, dynamic> _decode(http.Response res) {
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      return {
        'success': false,
        'message': 'Unexpected server response',
      };
    }
  }

  // ---------- Other banks ----------

  Future<List<Map<String, dynamic>>> getBanks() async {
    final res = await http.get(
      Uri.parse('$baseUrl/banks'),
      headers: _headers,
    );

    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Failed to load banks');
    }

    return List<Map<String, dynamic>>.from(body['data']);
  }

  Future<String> resolveBankAccount(
    String accountNumber,
    String bankCode,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/resolve-account'),
      headers: _headers,
      body: jsonEncode({
        'account_number': accountNumber,
        'account_bank': bankCode,
      }),
    );

    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(
        body['message'] ?? 'Could not verify account',
      );
    }

    return body['data']['account_name'] as String;
  }

  Future<String> localTransfer({
    required String accountId,
    required String accountNumber,
    required String accountName,
    required String bankCode,
    required String amount,
    required String pin,
    String? narration,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/external'),
      headers: _headers,
      body: jsonEncode({
        'account_id': accountId,
        'account_number': accountNumber,
        'account_name': accountName,
        'account_bank': bankCode,
        'amount': amount,
        'narration': narration ?? 'Transfer',
        'pin': pin,
      }),
    );

    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Transfer failed');
    }

    return body['data']['reference'] as String;
  }

  Future<String> getStatus(String reference) async {
    final res = await http.get(
      Uri.parse('$baseUrl/external/$reference'),
      headers: _headers,
    );

    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Could not check status');
    }

    final data = body['data'] as Map<String, dynamic>;
    if (data['approval_status'] == 'pending') return 'awaiting_approval';
    if (data['status'] == 'pending' &&
        data['approval_status'] == 'approved' &&
        data['provider_state'] == 'processing') {
      return 'processing';
    }
    return data['status'] as String;
  }

  // ---------- Novara to Novara ----------

  Future<String> resolveNovaraAccount(String accountNumber) async {
    final res = await http.post(
      Uri.parse('$baseUrl/novara/resolve'),
      headers: _headers,
      body: jsonEncode({
        'account_number': accountNumber,
      }),
    );

    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Account not found');
    }

    return body['data']['account_name'] as String;
  }

  Future<String> novaraTransfer({
    required String accountId,
    required String accountNumber,
    required String amount,
    required String pin,
    String? narration,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/novara'),
      headers: _headers,
      body: jsonEncode({
        'account_id': accountId,
        'account_number': accountNumber,
        'amount': amount,
        'narration': narration ?? 'Transfer',
        'pin': pin,
      }),
    );

    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Transfer failed');
    }

    return body['data']['reference'] as String;
  }

  Future<String> getNovaraStatus(String reference) async {
    final res = await http.get(
      Uri.parse('$apiRoot/transactions/${Uri.encodeComponent(reference)}'),
      headers: _headers,
    );
    final body = _decode(res);

    if (body['success'] != true) {
      throw Exception(body['message'] ?? 'Could not check status');
    }

    final transaction = body['transaction'] as Map<String, dynamic>;
    if (transaction['approval_status'] == 'pending') return 'awaiting_approval';
    return transaction['status'] as String;
  }
}

class TransferScreen extends StatefulWidget {
  final String authToken;
  final String accountId;

  const TransferScreen({
    super.key,
    required this.authToken,
    required this.accountId,
  });

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  late final TransferService _service =
      TransferService(widget.authToken);

  final _accountCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _narrationCtrl = TextEditingController();

  TransferMode _mode = TransferMode.novara;

  List<Map<String, dynamic>> _banks = [];

  String? _bankCode;
  String? _accountName;

  bool _loading = false;
  bool _banksRequested = false;

  bool get _isNovara => _mode == TransferMode.novara;

  Map<String, dynamic>? get _selectedBank {
    for (final bank in _banks) {
      if (bank['code'].toString() == _bankCode) {
        return bank;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _accountCtrl.dispose();
    _amountCtrl.dispose();
    _narrationCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  String _clean(Object e) {
    return e.toString().replaceFirst('Exception: ', '');
  }

  void _switchMode(TransferMode mode) {
    if (mode == _mode) return;

    setState(() {
      _mode = mode;
      _accountName = null;
      _bankCode = null;
      _accountCtrl.clear();
    });

    if (mode == TransferMode.local && !_banksRequested) {
      _loadBanks();
    }
  }

  Future<void> _loadBanks() async {
    _banksRequested = true;

    try {
      final banks = await _service.getBanks();

      if (mounted) {
        setState(() {
          _banks = banks;
        });
      }
    } catch (e) {
      _banksRequested = false;
      _snack(_clean(e));
    }
  }

  // ---------- SEARCH BANKS ----------

  Future<void> _chooseBank() async {
    if (_banks.isEmpty) {
      _snack('No banks available. Please try again.');
      return;
    }

    final searchCtrl = TextEditingController();

    final selectedBank =
        await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final searchText =
                searchCtrl.text.trim().toLowerCase();

            final filteredBanks = _banks.where((bank) {
              final name =
                  bank['name']?.toString().toLowerCase() ?? '';

              return name.contains(searchText);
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
                            color: Color(0xFF071426),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Select your bank',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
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
                        controller: searchCtrl,
                        autofocus: true,
                        onChanged: (_) {
                          setModalState(() {});
                        },
                        decoration: InputDecoration(
                          hintText: 'Search bank name...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    searchCtrl.clear();
                                    setModalState(() {});
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: const Color(0xFFF5F7FA),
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
                                  fontSize: 15,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filteredBanks.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final bank = filteredBanks[index];

                                final name =
                                    bank['name'].toString();

                                final code =
                                    bank['code'].toString();

                                final isSelected =
                                    code == _bankCode;

                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        const Color(0xFFF0F2F5),
                                    child: const Icon(
                                      Icons.account_balance,
                                      color: Color(0xFF071426),
                                      size: 20,
                                    ),
                                  ),
                                  title: Text(
                                    name,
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

    searchCtrl.dispose();

    if (!mounted || selectedBank == null) return;

    setState(() {
      _bankCode = selectedBank['code'].toString();
      _accountName = null;
    });

    // Verify again if the account number is already entered.
    if (_accountCtrl.text.trim().length == 10) {
      _verifyAccount();
    }
  }

  // ---------- VERIFY ACCOUNT ----------

  Future<void> _verifyAccount() async {
    final accountNumber = _accountCtrl.text.trim();

    if (accountNumber.length != 10) return;

    if (!_isNovara && _bankCode == null) return;

    final modeAtStart = _mode;
    final bankCodeAtStart = _bankCode;

    setState(() {
      _loading = true;
      _accountName = null;
    });

    try {
      final name = modeAtStart == TransferMode.novara
          ? await _service.resolveNovaraAccount(accountNumber)
          : await _service.resolveBankAccount(
              accountNumber,
              bankCodeAtStart!,
            );

      if (mounted &&
          modeAtStart == _mode &&
          accountNumber == _accountCtrl.text.trim() &&
          bankCodeAtStart == _bankCode) {
        setState(() {
          _accountName = name;
        });
      }
    } catch (e) {
      _snack(_clean(e));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ---------- CONFIRM WITH PIN ----------

  Future<String?> _confirmWithPin(String amountText) {
    final pinCtrl = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm transfer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send ₦$amountText to $_accountName?'),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Transaction PIN',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, pinCtrl.text);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    ).whenComplete(pinCtrl.dispose);
  }

  // ---------- SEND TRANSFER ----------

  Future<void> _send() async {
    final amountText = _amountCtrl.text.trim();
    final amount = double.tryParse(amountText);

    if ((!_isNovara && _bankCode == null) ||
        _accountName == null ||
        amount == null ||
        amount <= 0) {
      _snack(
        'Complete all fields and verify the account first',
      );
      return;
    }

    final pin = await _confirmWithPin(amountText);

    if (pin == null || pin.isEmpty) return;

    setState(() {
      _loading = true;
    });

    try {
      if (_isNovara) {
        final reference = await _service.novaraTransfer(
          accountId: widget.accountId,
          accountNumber: _accountCtrl.text.trim(),
          amount: amountText,
          pin: pin,
          narration: _narrationCtrl.text,
        );

        _snack('Transfer request submitted for approval...');
        final status = await _waitForFinalStatus(reference, novara: true);

        if (status == 'successful') {
          _snack('Transfer successful');
          if (mounted) Navigator.pop(context, true);
        } else if (status == 'failed') {
          _snack('Transfer request was declined.');
        } else if (status == 'awaiting_approval') {
          _snack('Transfer is awaiting administrator approval. Check transactions shortly.');
        } else {
          _snack('Transfer is awaiting administrator approval. Check transactions shortly.');
        }
      } else {
        final reference = await _service.localTransfer(
          accountId: widget.accountId,
          accountNumber: _accountCtrl.text.trim(),
          accountName: _accountName!,
          bankCode: _bankCode!,
          amount: amountText,
          pin: pin,
          narration: _narrationCtrl.text,
        );

        _snack('Transfer request submitted. Waiting for administrator approval...');

        final status = await _waitForFinalStatus(reference);

        if (status == 'successful') {
          _snack('Transfer successful');

          if (mounted) {
            Navigator.pop(context, true);
          }
        } else if (status == 'failed') {
          _snack(
            'Transfer failed. Your money has been returned.',
          );
        } else if (status == 'awaiting_approval') {
          _snack('Transfer is awaiting administrator approval. Check transactions shortly.');
        } else {
          _snack(
            'Transfer is still processing. Check your transactions shortly.',
          );
        }
      }
    } catch (e) {
      _snack(_clean(e));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ---------- CHECK TRANSFER STATUS ----------

  Future<String> _waitForFinalStatus(
    String reference, {
    bool novara = false,
  }) async {
    for (var i = 0; i < 10; i++) {
      await Future.delayed(const Duration(seconds: 3));

      if (!mounted) return 'pending';

      try {
        final status = novara
            ? await _service.getNovaraStatus(reference)
            : await _service.getStatus(reference);

        if (status != 'pending') {
          return status;
        }
      } catch (_) {
        // Retry status check.
      }
    }

    return 'pending';
  }

  // ---------- SCREEN ----------

  @override
  Widget build(BuildContext context) {
    final selectedBank = _selectedBank;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transfer Money'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<TransferMode>(
                segments: const [
                  ButtonSegment(
                    value: TransferMode.novara,
                    icon: Icon(Icons.account_balance),
                    label: Text('Novara to Novara'),
                  ),
                  ButtonSegment(
                    value: TransferMode.local,
                    icon: Icon(Icons.swap_horiz),
                    label: Text('Other banks'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: _loading
                    ? null
                    : (s) => _switchMode(s.first),
              ),
            ),

            const SizedBox(height: 20),

            if (!_isNovara) ...[
              // SEARCHABLE BANK SELECTOR
              InkWell(
                onTap: _loading ? null : _chooseBank,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Select bank',
                    prefixIcon: const Icon(
                      Icons.account_balance,
                    ),
                    suffixIcon: const Icon(
                      Icons.search,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    selectedBank == null
                        ? (_banks.isEmpty
                            ? 'Loading banks...'
                            : 'Search and select a bank')
                        : selectedBank['name'].toString(),
                    style: TextStyle(
                      color: selectedBank == null
                          ? Colors.grey
                          : Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),
            ],

            TextField(
              controller: _accountCtrl,
              keyboardType: TextInputType.number,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: _isNovara
                    ? 'Novara account number'
                    : 'Account number',
              ),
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
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Account name: $_accountName',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

            const SizedBox(height: 12),

            TextField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (NGN)',
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _narrationCtrl,
              decoration: const InputDecoration(
                labelText: 'Narration (optional)',
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _send,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Send'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}