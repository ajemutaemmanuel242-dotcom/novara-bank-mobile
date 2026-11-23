import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_service.dart';

class AccountsScreen extends StatefulWidget {
  final String? token;
  final VoidCallback? onViewAllTransactions;

  const AccountsScreen({
    super.key,
    this.token,
    this.onViewAllTransactions,
  });

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  static const Color navy = Color(0xFF102B55);
  static const Color blue = Color(0xFF2457A7);
  static const Color background = Color(0xFFF5F7FB);

  static const Set<String> _incomingTypes = {
    'deposit',
    'credit',
    'transfer_in',
    'transfer_received',
    'savings_withdrawal',
    'refund',
  };

  bool _loading = true;
  bool _showBalance = true;
  bool _transactionsFailed = false;

  String? _error;
  String? _token;

  Map<String, dynamic>? _user;
  Map<String, dynamic>? _account;

  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();

    _token = widget.token?.trim();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _readRouteArguments();
    });
  }

  void _readRouteArguments() {
    if (!mounted) return;

    // Prefer the token supplied directly through the constructor.
    if (_token != null && _token!.isNotEmpty) {
      _load();
      return;
    }

    // Otherwise, retrieve it from Navigator route arguments.
    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final receivedToken = arguments['token'];

      if (receivedToken is String &&
          receivedToken.trim().isNotEmpty) {
        _token = receivedToken.trim();

        final user = arguments['user'];

        if (user is Map) {
          _user = Map<String, dynamic>.from(user);
        }

        _load();
        return;
      }
    }

    setState(() {
      _loading = false;
      _error =
          'Your login session is missing. Please log in again.';
    });
  }

  String _clean(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _load({bool silent = false}) async {
    final token = _token;

    if (token == null || token.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error =
            'Your login session is missing. Please log in again.';
      });

      return;
    }

    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final response = await ApiService.getMyAccount(
        token: token,
      );

      final rawUser = response['user'];
      final rawAccount = response['account'];

      if (rawAccount is! Map) {
        throw Exception(
          'Your account details could not be loaded.',
        );
      }

      var transactions = <Map<String, dynamic>>[];
      var transactionsFailed = false;

      try {
        final txResponse = await ApiService.getTransactions(
          token: token,
          limit: 5,
        );

        final rawList = txResponse['transactions'];

        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map) {
              transactions.add(
                Map<String, dynamic>.from(item),
              );
            }
          }
        }
      } catch (_) {
        transactionsFailed = true;
      }

      if (!mounted) return;

      setState(() {
        if (rawUser is Map) {
          _user = Map<String, dynamic>.from(rawUser);
        }

        _account = Map<String, dynamic>.from(rawAccount);
        _transactions = transactions;
        _transactionsFailed = transactionsFailed;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _clean(error);
      });
    }
  }

  String _text(Map<String, dynamic>? map, String key) {
    return (map?[key] ?? '').toString().trim();
  }

  double _double(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    return value[0].toUpperCase() +
        value.substring(1).toLowerCase();
  }

  String _accountHolder() {
    final fullName = _text(_user, 'fullName');

    if (fullName.isNotEmpty) return fullName;

    final accountName = _text(_account, 'accountName');

    return accountName.isNotEmpty
        ? accountName
        : 'Not available';
  }

  String _accountType() {
    final type = _text(_account, 'accountType');

    if (type.isEmpty) return 'Account';

    return '${_capitalize(type)} Account';
  }

  String _maskAccount(String number) {
    if (number.length < 4) return '••••';

    return '•••• •••• ${number.substring(number.length - 4)}';
  }

  String _money(double amount) {
    final parts = amount.abs().toStringAsFixed(2).split('.');
    final whole = parts[0];
    final result = StringBuffer();

    for (int i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) {
        result.write(',');
      }

      result.write(whole[i]);
    }

    return '₦$result.${parts[1]}';
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(
      value?.toString() ?? '',
    )?.toLocal();

    if (date == null) return '';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day ${months[date.month - 1]} ${date.year}, $hour:$minute';
  }

  bool _isIncoming(Map<String, dynamic> transaction) {
    return _incomingTypes.contains(
      _text(transaction, 'transaction_type').toLowerCase(),
    );
  }

  String _transactionTitle(
    Map<String, dynamic> transaction,
  ) {
    final description = _text(transaction, 'description');

    if (description.isNotEmpty) return description;

    final type = _text(
      transaction,
      'transaction_type',
    ).replaceAll('_', ' ');

    return type.isEmpty ? 'Transaction' : _capitalize(type);
  }

  Widget _accountCard() {
    final available = _double(_account?['availableBalance']);
    final number = _text(_account, 'accountNumber');
    final name = _text(_account, 'accountName');

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_outlined,
                color: Colors.white,
                size: 28,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'NOVARA ACCOUNT',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Icon(
                Icons.verified_user_outlined,
                color: Colors.white70,
              ),
            ],
          ),
          const SizedBox(height: 26),
          const Text(
            'Available balance',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _showBalance
                      ? _money(available)
                      : '₦ ••••••••',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: _showBalance
                    ? 'Hide balance'
                    : 'Show balance',
                onPressed: () {
                  setState(() {
                    _showBalance = !_showBalance;
                  });
                },
                icon: Icon(
                  _showBalance
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  name.isEmpty ? _accountHolder() : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _maskAccount(number),
                style: const TextStyle(
                  color: Colors.white70,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool copyable = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value.isEmpty ? '-' : value,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (copyable && value.isNotEmpty)
            IconButton(
              tooltip: 'Copy account number',
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: value),
                );

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Account number copied'),
                  ),
                );
              },
              icon: const Icon(
                Icons.copy_outlined,
                color: blue,
              ),
            ),
        ],
      ),
    );
  }

  Widget _transactionTile(
    Map<String, dynamic> transaction,
  ) {
    final incoming = _isIncoming(transaction);
    final status = _text(transaction, 'status').toLowerCase();
    final date = _formatDate(transaction['created_at']);

    final subtitle = status.isEmpty || status == 'completed'
        ? date
        : '$date • ${_capitalize(status)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF0FA),
          child: Icon(
            incoming
                ? Icons.south_west
                : Icons.north_east,
            color: navy,
          ),
        ),
        title: Text(
          _transactionTitle(transaction),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(subtitle),
        trailing: Text(
          '${incoming ? '+' : '-'}${_money(_double(transaction['amount']))}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: incoming ? Colors.green.shade700 : navy,
          ),
        ),
      ),
    );
  }

  Widget _transactionsSection() {
    if (_transactionsFailed) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Text(
          'Recent transactions could not be loaded. Pull down to try again.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    if (_transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 44,
              color: blue,
            ),
            SizedBox(height: 10),
            Text(
              'No transactions yet',
              style: TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Your account activity will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _transactions.map(_transactionTile).toList(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 45,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 15),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: navy),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      color: navy,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          _accountCard(),
          const SizedBox(height: 22),
          const Text(
            'Account overview',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 14),
          _detailRow('Account holder', _accountHolder()),
          _detailRow(
            'Account number',
            _text(_account, 'accountNumber'),
            copyable: true,
          ),
          _detailRow('Account type', _accountType()),
          _detailRow(
            'Currency',
            _text(_account, 'currency'),
          ),
          _detailRow(
            'Account status',
            _capitalize(_text(_account, 'status')),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent transactions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              if (widget.onViewAllTransactions != null)
                TextButton(
                  onPressed: widget.onViewAllTransactions,
                  child: const Text('View all'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _transactionsSection(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: const Text(
          'My Account',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh account',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: navy),
              )
            : _account == null
                ? _buildError()
                : _buildContent(),
      ),
    );
  }
}