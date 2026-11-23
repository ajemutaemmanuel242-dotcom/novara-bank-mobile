
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../network/api_service.dart';

class StatementScreen extends StatefulWidget {
  final String? token;

  const StatementScreen({
    super.key,
    required this.token,
  });

  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<StatementScreen> {
  // ============================================================
  // NOVARA BANK COLOURS
  // ============================================================

  static const Color navy = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FA);
  static const Color textDark = Color(0xFF202A38);
  static const Color textGrey = Color(0xFF7A8494);
  static const Color border = Color(0xFFE7EAF0);

  static const int pageSize = 100;

  final ScrollController _scrollController = ScrollController();

  final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, HH:mm');
  final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');

  late DateTimeRange _dateRange;

  Map<String, dynamic>? _account;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _summary;

  List<Map<String, dynamic>> _transactions = [];

  bool _loading = true;
  bool _loadingMore = false;
  bool _downloadingPdf = false;
  bool _hasMore = false;

  String? _error;
  String? _accountError;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _dateRange = DateTimeRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month, now.day),
    );

    _scrollController.addListener(_onScroll);

    _load();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();

    super.dispose();
  }

  // ============================================================
  // CURRENCY FORMAT
  // ============================================================

  String _money(dynamic rawAmount, [dynamic rawCurrency]) {
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0;

    final currency = (rawCurrency ?? 'NGN')
        .toString()
        .trim()
        .toUpperCase();

    final symbol = switch (currency) {
      'NGN' => '₦',
      'USD' => r'$',
      'GBP' => '£',
      'EUR' => '€',
      _ => '$currency ',
    };

    return '$symbol${NumberFormat('#,##0.00', 'en_US').format(amount)}';
  }

  // ============================================================
  // LOAD ACCOUNT AND STATEMENT
  // ============================================================

  Future<void> _load({bool refresh = false}) async {
    final token = widget.token;

    if (token == null || token.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Your login session has expired. Please log in again.';
      });

      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _accountError = null;
      _transactions = [];
      _summary = null;
      _hasMore = false;
    });

    try {
      // Retrieve the logged-in customer's account.
      try {
        final accountResponse = await ApiService.getMyAccount(
          token: token,
        );

        if (!mounted) return;

        setState(() {
          _account = accountResponse['account'] is Map
              ? Map<String, dynamic>.from(accountResponse['account'])
              : null;

          _user = accountResponse['user'] is Map
              ? Map<String, dynamic>.from(accountResponse['user'])
              : null;
        });
      } catch (error) {
        if (!mounted) return;

        setState(() {
          _accountError = error.toString().replaceFirst('Exception: ', '');
        });
      }

      // Retrieve transactions for the selected statement period.
      final statementResponse = await ApiService.getStatement(
        token: token,
        from: _apiDateFormat.format(_dateRange.start),
        to: _apiDateFormat.format(_dateRange.end),
        limit: pageSize,
        offset: 0,
      );

      if (!mounted) return;

      setState(() {
        _transactions = _parseTransactions(statementResponse);
        _summary = _extractSummary(statementResponse);
        _hasMore = statementResponse['hasMore'] == true;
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

  // ============================================================
  // PARSE TRANSACTIONS
  // ============================================================

  List<Map<String, dynamic>> _parseTransactions(
    Map<String, dynamic> response,
  ) {
    final raw = response['transactions'];

    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // ============================================================
  // READ OPTIONAL BACKEND SUMMARY
  // ============================================================

  Map<String, dynamic>? _extractSummary(
    Map<String, dynamic> response,
  ) {
    final rawSummary = response['summary'];

    if (rawSummary is Map) {
      return Map<String, dynamic>.from(rawSummary);
    }

    final rawStatement = response['statement'];

    if (rawStatement is Map) {
      final statement = Map<String, dynamic>.from(rawStatement);

      if (statement['summary'] is Map) {
        return Map<String, dynamic>.from(statement['summary']);
      }

      return statement;
    }

    return null;
  }

  dynamic _summaryValue(List<String> possibleKeys) {
    if (_summary == null) return null;

    for (final key in possibleKeys) {
      if (_summary!.containsKey(key)) {
        return _summary![key];
      }
    }

    return null;
  }

  // ============================================================
  // LOAD OLDER STATEMENT TRANSACTIONS
  // ============================================================

  Future<void> _loadMore() async {
    final token = widget.token;

    if (_loading || _loadingMore || !_hasMore) return;

    if (token == null || token.trim().isEmpty) return;

    setState(() {
      _loadingMore = true;
    });

    try {
      final response = await ApiService.getStatement(
        token: token,
        from: _apiDateFormat.format(_dateRange.start),
        to: _apiDateFormat.format(_dateRange.end),
        limit: pageSize,
        offset: _transactions.length,
      );

      if (!mounted) return;

      setState(() {
        _transactions = [
          ..._transactions,
          ..._parseTransactions(response),
        ];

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

  // ============================================================
  // SCROLL PAGINATION
  // ============================================================

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.extentAfter < 250) {
      _loadMore();
    }
  }

  // ============================================================
  // SELECT STATEMENT DATE RANGE
  // ============================================================

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();

    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _dateRange,
      helpText: 'Select statement period',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: navy,
              onPrimary: Colors.white,
              secondary: gold,
              onSecondary: navy,
              surface: Colors.white,
              onSurface: textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected == null || !mounted) return;

    if (selected.start.isAfter(selected.end)) return;

    setState(() {
      _dateRange = selected;
    });

    await _load(refresh: true);
  }

  // ============================================================
  // TRANSACTION TYPE LABEL
  // ============================================================

  String _typeLabel(dynamic rawType) {
    final type = (rawType ?? 'transaction')
        .toString()
        .replaceAll('_', ' ')
        .trim();

    if (type.isEmpty) return 'Transaction';

    return type
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  // ============================================================
  // TRANSACTION DATE
  // ============================================================

  DateTime? _transactionDate(Map<String, dynamic> transaction) {
    return DateTime.tryParse(
      transaction['created_at']?.toString() ?? '',
    )?.toLocal();
  }

  // ============================================================
  // DOWNLOAD PDF STATEMENT
  // ============================================================

  Future<void> _downloadPdf() async {
    if (_downloadingPdf) return;

    if (_transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'There are no transactions to include in this PDF.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      return;
    }

    if (_hasMore) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please load all statement transactions before downloading the PDF.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );

      return;
    }

    setState(() {
      _downloadingPdf = true;
    });

    try {
      // Load Unicode fonts from Flutter assets.
      final regularFont = pw.Font.ttf(
        await rootBundle.load(
          'assets/fonts/NotoSans-Regular',
        ),
      );

      final boldFont = pw.Font.ttf(
        await rootBundle.load(
          'assets/fonts/NotoSans-Bold',
        ),
      );

      // Apply the fonts to the complete PDF document.
      final document = pw.Document(
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
        ),
      );

      final customerName =
          _user?['fullName']?.toString() ??
          _account?['accountName']?.toString() ??
          'Novara Bank Customer';

      final accountNumber =
          _account?['accountNumber']?.toString() ?? 'Unavailable';

      final accountType =
          _account?['accountType']?.toString() ?? 'Unavailable';

      final currency =
          _account?['currency']?.toString() ?? 'NGN';

      final availableBalance = _account?['availableBalance'];

      final openingBalance = _summaryValue([
        'openingBalance',
        'opening_balance',
      ]);

      final closingBalance = _summaryValue([
        'closingBalance',
        'closing_balance',
      ]);

      final totalCredits = _summaryValue([
        'totalCredits',
        'total_credits',
      ]);

      final totalDebits = _summaryValue([
        'totalDebits',
        'total_debits',
      ]);

      final pdfNavy = PdfColor.fromHex('#071426');
      final pdfGold = PdfColor.fromHex('#D6B36A');
      final pdfGrey = PdfColor.fromHex('#7A8494');

      final rows = <List<String>>[
        [
          'Date',
          'Description',
          'Reference',
          'Status',
          'Amount',
        ],
      ];

      for (final transaction in _transactions) {
        final date = _transactionDate(transaction);

        final description =
            transaction['description']?.toString().trim().isNotEmpty == true
                ? transaction['description'].toString()
                : _typeLabel(transaction['transaction_type']);

        rows.add([
          date == null ? 'Unknown' : _dateTimeFormat.format(date),
          description,
          transaction['reference']?.toString() ?? '-',
          transaction['status']?.toString() ?? 'Unknown',
          _money(
            transaction['amount'],
            transaction['currency'] ?? currency,
          ),
        ]);
      }

      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),

          header: (context) {
            return pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 12),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(
                    color: pdfGold,
                    width: 2,
                  ),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'NOVARA BANK',
                        style: pw.TextStyle(
                          color: pdfNavy,
                          fontSize: 19,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Banking Without Boundaries',
                        style: pw.TextStyle(
                          color: pdfGrey,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'ACCOUNT STATEMENT',
                    style: pw.TextStyle(
                      color: pdfNavy,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },

          build: (context) {
            return [
              pw.SizedBox(height: 20),

              pw.Text(
                'Customer Information',
                style: pw.TextStyle(
                  color: pdfNavy,
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.SizedBox(height: 10),

              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.5,
                ),
                children: [
                  _pdfInfoRow('Customer name', customerName),
                  _pdfInfoRow('Account number', accountNumber),
                  _pdfInfoRow('Account type', accountType),
                  _pdfInfoRow('Currency', currency),
                  _pdfInfoRow(
                    'Current available balance',
                    availableBalance == null
                        ? 'Unavailable'
                        : _money(availableBalance, currency),
                  ),
                  _pdfInfoRow(
                    'Statement period',
                    '${_dateFormat.format(_dateRange.start)} - '
                        '${_dateFormat.format(_dateRange.end)}',
                  ),
                ],
              ),

              pw.SizedBox(height: 20),

              pw.Text(
                'Statement Summary',
                style: pw.TextStyle(
                  color: pdfNavy,
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.SizedBox(height: 10),

              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.5,
                ),
                children: [
                  _pdfInfoRow(
                    'Opening balance',
                    openingBalance == null
                        ? 'Not provided by server'
                        : _money(openingBalance, currency),
                  ),
                  _pdfInfoRow(
                    'Total credits',
                    totalCredits == null
                        ? 'Not provided by server'
                        : _money(totalCredits, currency),
                  ),
                  _pdfInfoRow(
                    'Total debits',
                    totalDebits == null
                        ? 'Not provided by server'
                        : _money(totalDebits, currency),
                  ),
                  _pdfInfoRow(
                    'Closing balance',
                    closingBalance == null
                        ? 'Not provided by server'
                        : _money(closingBalance, currency),
                  ),
                ],
              ),

              pw.SizedBox(height: 22),

              pw.Text(
                'Transaction History',
                style: pw.TextStyle(
                  color: pdfNavy,
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.SizedBox(height: 10),

              pw.TableHelper.fromTextArray(
                headers: rows.first,
                data: rows.skip(1).toList(),
                headerDecoration: pw.BoxDecoration(
                  color: pdfNavy,
                ),
                headerStyle: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(
                  fontSize: 7,
                ),
                cellAlignment: pw.Alignment.centerLeft,
                cellPadding: const pw.EdgeInsets.all(5),
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.4,
                ),
              ),

              pw.SizedBox(height: 20),

              pw.Text(
                'This statement was generated electronically by Novara Bank.',
                style: pw.TextStyle(
                  color: pdfGrey,
                  fontSize: 8,
                ),
              ),
            ];
          },
        ),
      );

      final fileName =
          'Novara_Bank_Statement_'
          '${_apiDateFormat.format(_dateRange.start)}_'
          '${_apiDateFormat.format(_dateRange.end)}.pdf';

      await Printing.layoutPdf(
        name: fileName,
        onLayout: (format) async => document.save(),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not generate PDF: '
            '${error.toString().replaceFirst('Exception: ', '')}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _downloadingPdf = false;
        });
      }
    }
  }

  // ============================================================
  // PDF INFORMATION ROW
  // ============================================================

  pw.TableRow _pdfInfoRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Account Statement',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: navy,
                      ),
                    )
                  : _error != null
                      ? _buildError()
                      : RefreshIndicator(
                          onRefresh: () => _load(refresh: true),
                          color: navy,
                          child: ListView(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              18,
                              18,
                              18,
                              25,
                            ),
                            children: [
                              _buildAccountCard(),

                              const SizedBox(height: 18),

                              _buildDateSelector(),

                              const SizedBox(height: 18),

                              _buildSummary(),

                              const SizedBox(height: 22),

                              _buildTransactionHeading(),

                              const SizedBox(height: 12),

                              if (_transactions.isEmpty)
                                _buildEmpty()
                              else
                                ..._transactions.map(_buildTransaction),

                              if (_loadingMore)
                                const Padding(
                                  padding: EdgeInsets.all(20),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: navy,
                                    ),
                                  ),
                                ),

                              if (_hasMore && !_loadingMore)
                                Center(
                                  child: TextButton(
                                    onPressed: _loadMore,
                                    child: const Text(
                                      'Load older transactions',
                                      style: TextStyle(
                                        color: navy,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
            ),

            if (!_loading && _error == null)
              _buildPdfButton(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ACCOUNT CARD
  // ============================================================

  Widget _buildAccountCard() {
    final name =
        _user?['fullName']?.toString() ??
        _account?['accountName']?.toString() ??
        'Novara Customer';

    final accountNumber =
        _account?['accountNumber']?.toString() ?? 'Unavailable';

    final accountType =
        _account?['accountType']?.toString() ?? 'Account';

    final currency =
        _account?['currency']?.toString() ?? 'NGN';

    final balance = _account?['availableBalance'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_rounded,
                color: gold,
                size: 23,
              ),
              const SizedBox(width: 9),
              const Text(
                'NOVARA BANK',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  accountType,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          const Text(
            'ACCOUNT HOLDER',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'ACCOUNT NUMBER',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            accountNumber,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),

          const SizedBox(height: 22),

          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.15),
          ),

          const SizedBox(height: 17),

          const Text(
            'CURRENT AVAILABLE BALANCE',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            balance == null
                ? 'Unavailable'
                : _money(balance, currency),
            style: const TextStyle(
              color: gold,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),

          if (_accountError != null) ...[
            const SizedBox(height: 10),
            Text(
              'Account information could not be loaded: $_accountError',
              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // DATE SELECTOR
  // ============================================================

  Widget _buildDateSelector() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _chooseDateRange,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: navy,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Statement period',
                      style: TextStyle(
                        color: textGrey,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_dateFormat.format(_dateRange.start)} - '
                      '${_dateFormat.format(_dateRange.end)}',
                      style: const TextStyle(
                        color: textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.edit_calendar_outlined,
                color: navy,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // STATEMENT SUMMARY
  // ============================================================

  Widget _buildSummary() {
    final currency = _account?['currency']?.toString() ?? 'NGN';

    final opening = _summaryValue([
      'openingBalance',
      'opening_balance',
    ]);

    final credits = _summaryValue([
      'totalCredits',
      'total_credits',
    ]);

    final debits = _summaryValue([
      'totalDebits',
      'total_debits',
    ]);

    final closing = _summaryValue([
      'closingBalance',
      'closing_balance',
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Statement Summary',
          style: TextStyle(
            color: textDark,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Opening balance',
                opening == null ? 'Not available' : _money(opening, currency),
                Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                'Total credits',
                credits == null ? 'Not available' : _money(credits, currency),
                Icons.south_west_rounded,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Total debits',
                debits == null ? 'Not available' : _money(debits, currency),
                Icons.north_east_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                'Closing balance',
                closing == null ? 'Not available' : _money(closing, currency),
                Icons.account_balance_rounded,
              ),
            ),
          ],
        ),

        if (opening == null &&
            credits == null &&
            debits == null &&
            closing == null) ...[
          const SizedBox(height: 9),
          const Text(
            'Statement balances and totals will appear when the backend provides verified calculations.',
            style: TextStyle(
              color: textGrey,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: gold,
            size: 20,
          ),

          const SizedBox(height: 10),

          Text(
            title,
            style: const TextStyle(
              color: textGrey,
              fontSize: 10,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: textDark,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRANSACTION HEADING
  // ============================================================

  Widget _buildTransactionHeading() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Transaction History',
            style: TextStyle(
              color: textDark,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),

        Text(
          '${_transactions.length} transactions',
          style: const TextStyle(
            color: textGrey,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // TRANSACTION CARD
  // ============================================================

  Widget _buildTransaction(
    Map<String, dynamic> transaction,
  ) {
    final type = _typeLabel(transaction['transaction_type']);

    final date = _transactionDate(transaction);

    final description =
        transaction['description']?.toString().trim() ?? '';

    final reference =
        transaction['reference']?.toString() ?? '';

    final status =
        transaction['status']?.toString() ?? 'Unknown';

    final currency =
        transaction['currency'] ?? _account?['currency'] ?? 'NGN';

    final amount = _money(
      transaction['amount'],
      currency,
    );

    final normalizedStatus = status.toLowerCase();

    final successful = [
      'completed',
      'successful',
      'success',
    ].contains(normalizedStatus);

    final failed = [
      'failed',
      'rejected',
      'cancelled',
      'canceled',
    ].contains(normalizedStatus);

    final statusColor = successful
        ? const Color(0xFF168653)
        : failed
            ? Colors.redAccent
            : Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: gold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: navy,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textGrey,
                      fontSize: 11,
                    ),
                  ),
                ],

                if (reference.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Ref: $reference',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textGrey,
                      fontSize: 10,
                    ),
                  ),
                ],

                const SizedBox(height: 5),

                Text(
                  date == null
                      ? 'Unknown date'
                      : _dateTimeFormat.format(date),
                  style: const TextStyle(
                    color: textGrey,
                    fontSize: 10,
                  ),
                ),

                const SizedBox(height: 6),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Text(
            amount,
            style: const TextStyle(
              color: textDark,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 45,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            color: textGrey,
            size: 48,
          ),

          const SizedBox(height: 15),

          const Text(
            'No transactions found',
            style: TextStyle(
              color: textDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 7),

          const Text(
            'There are no transactions for the selected statement period.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textGrey,
              fontSize: 12,
            ),
          ),
        ],
      ),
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
              color: Colors.redAccent,
              size: 48,
            ),

            const SizedBox(height: 15),

            Text(
              _error ?? 'Unable to load your statement.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: textDark,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 18),

            ElevatedButton(
              onPressed: () => _load(),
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

  // ============================================================
  // PDF BUTTON
  // ============================================================

  Widget _buildPdfButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 15),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: border),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: _downloadingPdf ? null : _downloadPdf,
          icon: _downloadingPdf
              ? const SizedBox(
                  height: 19,
                  width: 19,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.picture_as_pdf_rounded),
          label: Text(
            _downloadingPdf
                ? 'Preparing PDF...'
                : 'Download Statement PDF',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            disabledBackgroundColor: navy.withValues(alpha: 0.6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }
}
