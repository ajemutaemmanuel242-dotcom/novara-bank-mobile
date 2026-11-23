import 'package:flutter/material.dart';

import '../network/api_service.dart';
import '../utils/transaction_formatters.dart';

class TransactionsScreen extends StatefulWidget {
  final String? token;

  const TransactionsScreen({
    super.key,
    required this.token,
  });

  @override
  State<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  static const Color primary = Color(0xFF145C42);
  static const Color background = Color(0xFFF5F7F6);
  static const Color textDark = Color(0xFF202923);
  static const Color textGrey = Color(0xFF7B857F);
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

  List<Map<String, dynamic>> _parse(
    Map<String, dynamic> response,
  ) {
    final raw = response['transactions'];
    final List<Map<String, dynamic>> list = [];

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
        _error =
            'Your login session is missing. Please log in again.';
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
        _error = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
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
            error.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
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

    final code =
        (currency ?? 'NGN').toString().trim().toUpperCase();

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
    final parsed =
        DateTime.tryParse(value?.toString() ?? '')?.toLocal();

    if (parsed == null) return 'Unknown date';

    String two(int number) => number.toString().padLeft(2, '0');

    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year}, '
        '${two(parsed.hour)}:${two(parsed.minute)}';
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

      case 'bill_payment':
        return Icons.receipt_long_rounded;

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

      case 'savings_withdrawal':
      case 'novara_transfer_out':
      case 'external_transfer':
        return primary;

      default:
        return const Color(0xFF247449);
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

  // ============================================================
  // DESCRIPTION
  // ============================================================

  String _description(Map<String, dynamic> item) {
    return (item['description'] ?? '').toString().trim();
  }

  // ============================================================
  // TRANSACTION DETAILS
  // ============================================================

  void _showDetails(Map<String, dynamic> item) {
    final type =
        (item['transaction_type'] ?? '').toString();

    final status =
        (item['status'] ?? '').toString();

    final description = _description(item);

    final recipient =
        (item['recipient_account_number'] ?? '').toString().trim();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              22,
              14,
              22,
              24,
            ),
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

                  const SizedBox(height: 22),

                  Center(
                    child: Column(
                      children: [
                        Container(
                          height: 58,
                          width: 58,
                          decoration: BoxDecoration(
                            color: _typeColor(type).withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            _typeIcon(type),
                            color: _typeColor(type),
                            size: 29,
                          ),
                        ),

                        const SizedBox(height: 14),

                        Text(
                          _money(
                            item['amount'],
                            item['currency'],
                          ),
                          style: const TextStyle(
                            color: textDark,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          transactionTitle(type),
                          style: const TextStyle(
                            color: textGrey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Divider(height: 1),

                  _detailRow(
                    'Status',
                    transactionStatusLabel(status),
                    valueColor: _statusColor(status),
                  ),

                  _detailRow(
                    'Date',
                    _date(item['created_at']),
                  ),

                  _detailRow(
                    'Reference',
                    (item['reference'] ?? '-').toString(),
                  ),

                  if (description.isNotEmpty)
                    _detailRow(
                      'Description',
                      description,
                    ),

                  if (recipient.isNotEmpty)
                    _detailRow(
                      'Recipient account',
                      recipient,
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
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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
    final type =
        (item['transaction_type'] ?? '').toString();

    final status =
        (item['status'] ?? '').toString();

    final description = _description(item);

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
        ),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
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
                    transactionTitle(type),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    description.isNotEmpty
                        ? description
                        : _date(item['created_at']),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textGrey,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    _date(item['created_at']),
                    style: const TextStyle(
                      color: textGrey,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _money(
                    item['amount'],
                    item['currency'],
                  ),
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  transactionStatusLabel(status),
                  style: TextStyle(
                    color: _statusColor(status),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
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
              style: const TextStyle(
                color: textDark,
              ),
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
    if (_items.isEmpty) {
      return _buildEmpty();
    }

    final bool showFooter = _hasMore || _loadingMore;

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        20,
        12,
        20,
        30,
      ),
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
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: background,
        foregroundColor: textDark,
        elevation: 0,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: primary,
                ),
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