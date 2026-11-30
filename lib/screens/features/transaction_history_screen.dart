import 'package:flutter/material.dart';

import '../network/api_service.dart';

class TransactionsScreen extends StatefulWidget {
  final String? token;

  const TransactionsScreen({
    super.key,
    required this.token,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  // Novara Bank colours
  static const Color primary = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FA);
  static const Color textDark = Color(0xFF202923);
  static const Color textGrey = Color(0xFF7A8494);
  static const Color borderColor = Color(0xFFE7ECE8);

  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _items = [];

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // DATA
  // ============================================================

  List<Map<String, dynamic>> _parse(Map<String, dynamic> response) {
    final raw = response['transactions'];
    final list = <Map<String, dynamic>>[];

    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          list.add(Map<String, dynamic>.from(item));
        }
      }
    }

    return list;
  }

  Future<void> _load({bool refresh = false}) async {
    final String? token = widget.token;

    if (token == null || token.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Your login session is missing. Please log in again.';
      });
      return;
    }

    if (!refresh) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final response = await ApiService.getTransactions(
        token: token,
        limit: _pageSize,
        offset: 0,
      );

      if (!mounted) return;

      setState(() {
        _items = _parse(response);
        _hasMore = response['hasMore'] == true;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadMore() async {
    final String? token = widget.token;

    if (_loading || _loadingMore || !_hasMore) return;
    if (token == null || token.trim().isEmpty) return;

    setState(() {
      _loadingMore = true;
    });

    try {
      final response = await ApiService.getTransactions(
        token: token,
        limit: _pageSize,
        offset: _items.length,
      );

      if (!mounted) return;

      setState(() {
        _items = [..._items, ..._parse(response)];
        _hasMore = response['hasMore'] == true;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingMore = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  // ============================================================
  // FORMATTING
  // ============================================================

  double _number(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value, dynamic currency) {
    final amount = _number(value);
    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

    final code = (currency ?? 'NGN').toString().trim().toUpperCase();

    String symbol;

    switch (code) {
      case 'NGN':
        symbol = '₦';
        break;
      case 'USD':
        symbol = r'$';
        break;
      case 'GBP':
        symbol = '£';
        break;
      case 'EUR':
        symbol = '€';
        break;
      default:
        symbol = '$code ';
    }

    return '$symbol$whole.${parts[1]}';
  }

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '')?.toLocal();

    if (parsed == null) return 'Unknown date';

    String two(int number) => number.toString().padLeft(2, '0');

    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year}, '
        '${two(parsed.hour)}:${two(parsed.minute)}';
  }

  String? _name(dynamic value) {
    final result = (value ?? '').toString().trim();
    return result.isEmpty ? null : result;
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'novara_transfer_out':
        return 'Novara transfer';
      case 'novara_transfer_in':
        return 'Novara transfer';
      case 'external_transfer':
        return 'Bank transfer';
      case 'savings_deposit':
        return 'Savings deposit';
      case 'savings_withdrawal':
        return 'Savings withdrawal';
      case 'automatic_savings':
        return 'Automatic savings';
      case 'airtime_purchase':
        return 'Airtime purchase';
      case 'data_purchase':
        return 'Data purchase';
      case 'bill_payment':
        return 'Bill payment';
      case 'withdrawal':
        return 'Withdrawal';
      case 'deposit':
        return 'Deposit';
      default:
        final words = type.replaceAll('_', ' ').trim();

        if (words.isEmpty) return 'Transaction';

        return words[0].toUpperCase() + words.substring(1);
    }
  }

  String _transactionTitle(Map<String, dynamic> item) {
    final type = (item['transaction_type'] ?? '').toString();

    final sender = _name(item['sender_name']);
    final receiver = _name(item['receiver_name']);

    if (type == 'novara_transfer_out' ||
        type == 'external_transfer') {
      if (receiver != null) {
        return 'Transfer to $receiver';
      }

      return type == 'external_transfer'
          ? 'Bank transfer'
          : 'Novara transfer';
    }

    if (type == 'novara_transfer_in') {
      if (sender != null) {
        return 'Transfer from $sender';
      }

      return 'Novara transfer received';
    }

    return _typeLabel(type);
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'savings_deposit':
        return Icons.savings_rounded;
      case 'savings_withdrawal':
        return Icons.account_balance_wallet_rounded;
      case 'automatic_savings':
        return Icons.autorenew_rounded;
      case 'novara_transfer_in':
        return Icons.call_received_rounded;
      case 'novara_transfer_out':
      case 'external_transfer':
        return Icons.call_made_rounded;
      case 'airtime_purchase':
        return Icons.phone_android_rounded;
      case 'data_purchase':
        return Icons.wifi_rounded;
      case 'withdrawal':
        return Icons.money_off_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'novara_transfer_in':
      case 'savings_deposit':
        return const Color(0xFF247449);
      case 'novara_transfer_out':
      case 'external_transfer':
      case 'savings_withdrawal':
        return primary;
      default:
        return const Color(0xFF2457A7);
    }
  }

  Color _statusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'completed':
      case 'successful':
      case 'success':
        return const Color(0xFF247449);
      case 'pending':
      case 'processing':
      case 'needs_review':
        return const Color(0xFFB7791F);
      default:
        return Colors.red;
    }
  }

  String _statusLabel(String status) {
    final value = status.trim();

    if (value.isEmpty) return 'Unknown';

    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  // ============================================================
  // TRANSACTION DETAILS
  // ============================================================

  void _showDetails(Map<String, dynamic> item) {
    final type = (item['transaction_type'] ?? '').toString();
    final status = (item['customer_status'] ?? item['status'] ?? '').toString();
    final description = (item['description'] ?? '').toString().trim();

    final sender = _name(item['sender_name']);
    final receiver = _name(item['receiver_name']);

    final recipientAccount =
        (item['recipient_account_number'] ?? '').toString().trim();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 45,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Center(
                    child: Column(
                      children: [
                        Container(
                          height: 62,
                          width: 62,
                          decoration: BoxDecoration(
                            color: gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            _typeIcon(type),
                            color: primary,
                            size: 30,
                          ),
                        ),

                        const SizedBox(height: 15),

                        Text(
                          _money(item['amount'], item['currency']),
                          style: const TextStyle(
                            color: primary,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                          _transactionTitle(item),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: textGrey,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 13),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(status).withValues(
                              alpha: 0.10,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _statusLabel(status),
                            style: TextStyle(
                              color: _statusColor(status),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Divider(height: 1),

                  if (sender != null || receiver != null) ...[
                    const SizedBox(height: 20),

                    const Text(
                      'TRANSFER INFORMATION',
                      style: TextStyle(
                        color: textGrey,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 10),

                    if (sender != null)
                      _detailRow('Sender', sender),

                    if (receiver != null)
                      _detailRow('Receiver', receiver),

                    const SizedBox(height: 8),
                    const Divider(height: 1),
                  ],

                  const SizedBox(height: 8),

                  _detailRow('Transaction type', _typeLabel(type)),

                  _detailRow('Date and time', _date(item['created_at'])),

                  _detailRow(
                    'Reference',
                    (item['reference'] ?? '-').toString(),
                  ),

                  if (recipientAccount.isNotEmpty)
                    _detailRow('Recipient account', recipientAccount),

                  if (description.isNotEmpty)
                    _detailRow('Description', description),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 49,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: textGrey,
                fontSize: 12,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? textDark,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRANSACTION ITEM
  // ============================================================

  Widget _buildItem(Map<String, dynamic> item) {
    final type = (item['transaction_type'] ?? '').toString();
    final status = (item['customer_status'] ?? item['status'] ?? '').toString();
    final color = _typeColor(type);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _showDetails(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.025),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 47,
              width: 47,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                _typeIcon(type),
                color: color,
                size: 23,
              ),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _transactionTitle(item),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    _date(item['created_at']),
                    style: const TextStyle(
                      color: textGrey,
                      fontSize: 11,
                    ),
                  ),

                  if (_name(item['reference']) != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Ref: ${item['reference']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: textGrey,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 8),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _money(item['amount'], item['currency']),
                  style: const TextStyle(
                    color: primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  _statusLabel(status),
                  style: TextStyle(
                    color: _statusColor(status),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(30),
      children: const [
        SizedBox(height: 90),

        Icon(
          Icons.receipt_long_rounded,
          color: textGrey,
          size: 52,
        ),

        SizedBox(height: 16),

        Text(
          'No transactions yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),

        SizedBox(height: 8),

        Text(
          'Your transaction history will appear here.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textGrey,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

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
              style: const TextStyle(color: textDark),
            ),

            const SizedBox(height: 15),

            ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TRANSACTION LIST
  // ============================================================

  Widget _buildList() {
    if (_items.isEmpty) return _buildEmpty();

    final bool showFooter = _hasMore || _loadingMore;

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      itemCount: _items.length + (showFooter ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: primary,
                ),
              ),
            ),
          );
        }

        return _buildItem(_items[index]);
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Transactions',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _load(refresh: true),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh transactions',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: primary),
              )
            : _error != null && _items.isEmpty
                ? _buildError()
                : RefreshIndicator(
                    onRefresh: () => _load(refresh: true),
                    color: primary,
                    child: _buildList(),
                  ),
      ),
    );
  }
}