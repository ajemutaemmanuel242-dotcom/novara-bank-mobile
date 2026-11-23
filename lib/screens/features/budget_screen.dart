import 'package:flutter/material.dart';

import '../network/api_service.dart';

class BudgetScreen extends StatefulWidget {
  final String token;

  const BudgetScreen({super.key, required this.token});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  static const Color navy = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FB);
  static const Color muted = Color(0xFF7A8494);

  bool _loading = true;
  bool _saving = false;
  String? _error;

  int? _accountId;
  String _currency = 'NGN';

  List<Map<String, dynamic>> _budgets = [];

  final List<String> _categories = [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Entertainment',
    'Health',
    'Education',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ============================================================
  // LOAD ACCOUNT AND BUDGETS
  // ============================================================

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final accountResponse = await ApiService.getBudgetAccount(
        token: widget.token,
      );

      final account = accountResponse['account'];

      if (account is! Map) {
        throw Exception('Could not retrieve your bank account.');
      }

      final rawId = account['id'] ?? account['accountId'];

      final accountId = rawId is num
          ? rawId.toInt()
          : int.tryParse(rawId?.toString() ?? '');

      if (accountId == null || accountId < 1) {
        throw Exception('Your bank account ID could not be found.');
      }

      final budgetResponse = await ApiService.getBudgets(token: widget.token);

      final rawBudgets = budgetResponse['budgets'];

      final budgets = <Map<String, dynamic>>[];

      if (rawBudgets is List) {
        for (final item in rawBudgets) {
          if (item is Map) {
            budgets.add(Map<String, dynamic>.from(item));
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _accountId = accountId;
        _currency = (account['currency'] ?? 'NGN').toString().trim();
        _budgets = budgets;
        _loading = false;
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
  // HELPERS
  // ============================================================

  double _number(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _integer(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    final amount = _number(value);
    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

    String symbol;

    switch (_currency.toUpperCase()) {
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
        symbol = '$_currency ';
    }

    return '$symbol$whole.${parts[1]}';
  }

  String _date(dynamic value) {
    if (value == null) return 'Not specified';

    final parsed = DateTime.tryParse(value.toString());

    if (parsed == null) return value.toString();

    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/'
        '${parsed.year}';
  }

  String _periodLabel(String period) {
    switch (period.toLowerCase()) {
      case 'weekly':
        return 'Weekly';
      case 'yearly':
        return 'Yearly';
      default:
        return 'Monthly';
    }
  }

  double _spent(Map<String, dynamic> budget) {
    return _number(budget['spent_amount']);
  }

  double _limit(Map<String, dynamic> budget) {
    return _number(budget['budget_amount']);
  }

  double _remaining(Map<String, dynamic> budget) {
    final remaining = budget['remaining_amount'];

    if (remaining != null) {
      return _number(remaining);
    }

    return _limit(budget) - _spent(budget);
  }

  double _progress(Map<String, dynamic> budget) {
    final limit = _limit(budget);

    if (limit <= 0) return 0;

    return (_spent(budget) / limit).clamp(0.0, 1.0);
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'bills':
        return Icons.receipt_long_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      case 'health':
        return Icons.health_and_safety_rounded;
      case 'education':
        return Icons.school_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  /// Disposes controllers only after the dialog's closing animation has
  /// finished. Disposing immediately after `await showDialog(...)` causes
  /// "A TextEditingController was used after being disposed", because the
  /// dialog is still on screen (and rebuilding) while it fades out.
  void _disposeLater(List<TextEditingController> controllers) {
    Future.delayed(const Duration(milliseconds: 500), () {
      for (final controller in controllers) {
        controller.dispose();
      }
    });
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  InputDecoration _inputDecoration(String hint, {String? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      filled: true,
      fillColor: background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  // ============================================================
  // CREATE AND EDIT BUDGET
  // ============================================================

  Future<void> _showBudgetDialog({Map<String, dynamic>? existingBudget}) async {
    if (!mounted || _saving) return;

    final editing = existingBudget != null;

    final formKey = GlobalKey<FormState>();

    final existingCategory = (existingBudget?['category'] ?? '').toString();

    final categoryController = TextEditingController(
      text: _categories.contains(existingCategory)
          ? existingCategory
          : _categories.first,
    );

    final amountController = TextEditingController(
      text: editing
          ? _number(existingBudget['budget_amount']).toStringAsFixed(2)
          : '',
    );

    final existingPeriod = (existingBudget?['period'] ?? 'monthly')
        .toString()
        .toLowerCase();

    String period = ['weekly', 'monthly', 'yearly'].contains(existingPeriod)
        ? existingPeriod
        : 'monthly';

    DateTime startDate = editing
        ? DateTime.tryParse(existingBudget['start_date']?.toString() ?? '') ??
              DateTime.now()
        : DateTime.now();

    DateTime endDate = editing
        ? DateTime.tryParse(existingBudget['end_date']?.toString() ?? '') ??
              DateTime.now().add(const Duration(days: 30))
        : DateTime.now().add(const Duration(days: 30));

    if (endDate.isBefore(startDate)) {
      endDate = startDate;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                editing ? 'Edit Budget' : 'Create Budget',
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: categoryController.text,
                        decoration: _inputDecoration('Select category'),
                        items: _categories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            categoryController.text = value;
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Budget Amount',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _inputDecoration(
                          'Enter budget amount',
                          prefix: _currency == 'NGN' ? '₦' : null,
                        ),
                        validator: (value) {
                          final amount = double.tryParse(value?.trim() ?? '');

                          if (amount == null || amount <= 0) {
                            return 'Enter a valid amount';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Budget Period',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: period,
                        decoration: _inputDecoration('Select period'),
                        items: const [
                          DropdownMenuItem(
                            value: 'weekly',
                            child: Text('Weekly'),
                          ),
                          DropdownMenuItem(
                            value: 'monthly',
                            child: Text('Monthly'),
                          ),
                          DropdownMenuItem(
                            value: 'yearly',
                            child: Text('Yearly'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              period = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Start Date',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: editing
                            ? null
                            : () async {
                                final selected = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: startDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );

                                if (selected != null) {
                                  setDialogState(() {
                                    startDate = selected;

                                    if (endDate.isBefore(startDate)) {
                                      endDate = startDate;
                                    }
                                  });
                                }
                              },
                        icon: const Icon(Icons.calendar_today),
                        label: Text(_date(startDate.toIso8601String())),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'End Date',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final selected = await showDatePicker(
                            context: dialogContext,
                            initialDate: endDate.isBefore(startDate)
                                ? startDate
                                : endDate,
                            firstDate: startDate,
                            lastDate: DateTime(2100),
                          );

                          if (selected != null) {
                            setDialogState(() {
                              endDate = selected;
                            });
                          }
                        },
                        icon: const Icon(Icons.event),
                        label: Text(_date(endDate.toIso8601String())),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(false);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;

                    if (endDate.isBefore(startDate)) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'End date cannot be before start date.',
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.of(dialogContext).pop(true);
                  },
                  child: Text(editing ? 'Update' : 'Create'),
                ),
              ],
            );
          },
        );
      },
    );

    // Read the values BEFORE scheduling disposal.
    final selectedCategory = categoryController.text.trim();
    final amountText = amountController.text.trim();

    // Dispose only after the dialog has finished closing.
    _disposeLater([categoryController, amountController]);

    if (result != true || !mounted) {
      return;
    }

    final amount = double.parse(amountText);

    final start = startDate.toIso8601String().split('T').first;
    final end = endDate.toIso8601String().split('T').first;

    await _saveBudget(
      editing: editing,
      budgetId: editing ? _integer(existingBudget['id']) : null,
      category: selectedCategory,
      amount: amount,
      period: period,
      startDate: start,
      endDate: end,
    );
  }

  Future<void> _saveBudget({
    required bool editing,
    int? budgetId,
    required String category,
    required double amount,
    required String period,
    required String startDate,
    required String endDate,
  }) async {
    if (_saving) return;

    if (_accountId == null && !editing) {
      _message('Your bank account could not be found.');
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      if (editing) {
        await ApiService.updateBudget(
          token: widget.token,
          budgetId: budgetId!,
          category: category,
          budgetAmount: amount,
          period: period,
          endDate: endDate,
        );
      } else {
        await ApiService.createBudget(
          token: widget.token,
          accountId: _accountId!,
          category: category,
          budgetAmount: amount,
          period: period,
          startDate: startDate,
          endDate: endDate,
        );
      }

      if (!mounted) return;

      _message(
        editing
            ? 'Budget updated successfully.'
            : 'Budget created successfully.',
      );

      await _loadData();
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ============================================================
  // RECORD SPENDING
  // ============================================================

  Future<void> _showSpendingDialog(Map<String, dynamic> budget) async {
    if (!mounted || _saving) return;

    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Record Spending',
            style: TextStyle(color: navy, fontWeight: FontWeight.w800),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Budget: ${budget['category']}',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _inputDecoration(
                    'Amount spent',
                    prefix: _currency == 'NGN' ? '₦' : null,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');

                    if (amount == null || amount <= 0) {
                      return 'Enter a valid amount';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: descriptionController,
                  maxLength: 150,
                  decoration: _inputDecoration('Description (optional)'),
                ),
                const SizedBox(height: 5),
                const Text(
                  'This records spending in your budget tracker. '
                  'It does not debit your bank account.',
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Save Spending'),
            ),
          ],
        );
      },
    );

    // Read the values BEFORE scheduling disposal.
    final amountText = amountController.text.trim();
    final descriptionText = descriptionController.text.trim();

    // Dispose only after the dialog has finished closing.
    _disposeLater([amountController, descriptionController]);

    if (result == true && mounted) {
      await _recordSpending(
        budgetId: _integer(budget['id']),
        amount: double.parse(amountText),
        description: descriptionText,
      );
    }
  }

  Future<void> _recordSpending({
    required int budgetId,
    required double amount,
    required String description,
  }) async {
    if (_saving) return;

    setState(() {
      _saving = true;
    });

    try {
      await ApiService.addBudgetSpending(
        token: widget.token,
        budgetId: budgetId,
        amount: amount,
        description: description,
      );

      if (!mounted) return;

      _message('Budget spending recorded successfully.');

      await _loadData();
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ============================================================
  // BUDGET HISTORY - LIFECYCLE SAFE
  // ============================================================

  Future<void> _showHistory(Map<String, dynamic> budget) async {
    if (!mounted) return;

    final navigator = Navigator.of(context, rootNavigator: true);

    // Open the loading dialog on the root navigator.
    final loadingDialog = showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (dialogContext) {
        return const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator(color: gold)),
        );
      },
    );

    try {
      final response = await ApiService.getBudgetHistory(
        token: widget.token,
        budgetId: _integer(budget['id']),
      );

      if (!mounted) {
        if (navigator.mounted && navigator.canPop()) {
          navigator.pop();
        }
        await loadingDialog;
        return;
      }

      // Close only the loading dialog.
      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }

      await loadingDialog;

      if (!mounted) return;

      final rawHistory = response['history'];

      final history = <Map<String, dynamic>>[];

      if (rawHistory is List) {
        for (final item in rawHistory) {
          if (item is Map) {
            history.add(Map<String, dynamic>.from(item));
          }
        }
      }

      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetContext) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                height: MediaQuery.of(sheetContext).size.height * 0.65,
                child: Column(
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
                    const SizedBox(height: 20),
                    Text(
                      '${budget['category']} History',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Expanded(
                      child: history.isEmpty
                          ? const Center(
                              child: Text(
                                'No spending history yet.',
                                style: TextStyle(color: muted),
                              ),
                            )
                          : ListView.separated(
                              itemCount: history.length,
                              separatorBuilder: (context, index) {
                                return const Divider(height: 20);
                              },
                              itemBuilder: (context, index) {
                                final item = history[index];

                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const CircleAvatar(
                                    backgroundColor: background,
                                    child: Icon(
                                      Icons.receipt_long_rounded,
                                      color: navy,
                                    ),
                                  ),
                                  title: Text(
                                    (item['description'] ??
                                            item['category'] ??
                                            'Budget spending')
                                        .toString(),
                                    style: const TextStyle(
                                      color: navy,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    _date(item['transaction_date']),
                                  ),
                                  trailing: Text(
                                    _money(item['amount']),
                                    style: const TextStyle(
                                      color: navy,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (error) {
      // Close the loading dialog if it is still open.
      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }

      await loadingDialog;

      if (!mounted) return;

      _message(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ============================================================
  // CANCEL BUDGET
  // ============================================================

  Future<void> _cancelBudget(Map<String, dynamic> budget) async {
    if (!mounted || _saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Budget'),
          content: Text(
            'Are you sure you want to cancel the '
            '${budget['category']} budget?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Keep Budget'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Cancel Budget'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _saving = true;
    });

    try {
      await ApiService.deleteBudget(
        token: widget.token,
        budgetId: _integer(budget['id']),
      );

      if (!mounted) return;

      _message('Budget cancelled successfully.');

      await _loadData();
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ============================================================
  // SUMMARY
  // ============================================================

  double get _totalBudget {
    return _budgets.fold(0, (total, budget) => total + _limit(budget));
  }

  double get _totalSpent {
    return _budgets.fold(0, (total, budget) => total + _spent(budget));
  }

  double get _totalRemaining {
    return _totalBudget - _totalSpent;
  }

  // ============================================================
  // MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        foregroundColor: navy,
        title: const Text(
          'My Budget',
          style: TextStyle(color: navy, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh budgets',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : () => _showBudgetDialog(),
        backgroundColor: navy,
        foregroundColor: gold,
        icon: const Icon(Icons.add),
        label: const Text(
          'Create Budget',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: navy))
          : _error != null
          ? _buildError()
          : RefreshIndicator(
              onRefresh: _loadData,
              color: navy,
              child: _buildContent(),
            ),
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
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: navy),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: _loadData,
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
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
      children: [
        _buildSummaryCard(),
        const SizedBox(height: 25),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Your Budgets',
                style: TextStyle(
                  color: navy,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${_budgets.length} budgets',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (_budgets.isEmpty)
          _buildEmptyState()
        else
          ..._budgets.map(_buildBudgetCard),
        if (_saving) ...[
          const SizedBox(height: 20),
          const Center(child: CircularProgressIndicator(color: navy)),
        ],
      ],
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _buildSummaryCard() {
    final progress = _totalBudget <= 0
        ? 0.0
        : (_totalSpent / _totalBudget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF102743), Color(0xFF071426)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Budget',
            style: TextStyle(color: Color(0xFFD7DEE8), fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            _money(_totalBudget),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(child: _summaryItem('Total Spent', _money(_totalSpent))),
              Expanded(
                child: _summaryItem('Remaining', _money(_totalRemaining)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(gold),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '${(progress * 100).toStringAsFixed(1)}% of your total budget spent',
            style: const TextStyle(color: Color(0xFFD7DEE8), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String title, String amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: Color(0xFFD7DEE8), fontSize: 11),
        ),
        const SizedBox(height: 6),
        Text(
          amount,
          style: const TextStyle(
            color: gold,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INDIVIDUAL BUDGET CARD
  // ============================================================

  Widget _buildBudgetCard(Map<String, dynamic> budget) {
    final category = (budget['category'] ?? 'Other').toString();
    final spent = _spent(budget);
    final limit = _limit(budget);
    final remaining = _remaining(budget);
    final progress = _progress(budget);

    final status = (budget['status'] ?? 'active').toString();
    final isOverBudget = spent > limit;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F4F8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_categoryIcon(category), color: navy, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_periodLabel((budget['period'] ?? 'monthly').toString())} budget',
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showBudgetDialog(existingBudget: budget);
                  } else if (value == 'history') {
                    _showHistory(budget);
                  } else if (value == 'cancel') {
                    _cancelBudget(budget);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit Budget')),
                  PopupMenuItem(
                    value: 'history',
                    child: Text('Spending History'),
                  ),
                  PopupMenuItem(value: 'cancel', child: Text('Cancel Budget')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _amountColumn('Spent', _money(spent))),
              Expanded(child: _amountColumn('Budget', _money(limit))),
              Expanded(child: _amountColumn('Remaining', _money(remaining))),
            ],
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE9EDF3),
              valueColor: AlwaysStoppedAnimation(
                isOverBudget ? Colors.redAccent : navy,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  isOverBudget
                      ? 'You have exceeded this budget.'
                      : '${(progress * 100).toStringAsFixed(1)}% used',
                  style: TextStyle(
                    color: isOverBudget ? Colors.red : muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Ends ${_date(budget['end_date'])}',
                style: const TextStyle(color: muted, fontSize: 10),
              ),
            ],
          ),
          if (status.toLowerCase() == 'active') ...[
            const SizedBox(height: 17),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _saving ? null : () => _showSpendingDialog(budget),
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('Record Spending'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: navy,
                  side: const BorderSide(color: gold),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _amountColumn(String title, String amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 6),
        Text(
          amount,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: navy,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
      child: Column(
        children: [
          const Icon(Icons.pie_chart_outline_rounded, color: gold, size: 55),
          const SizedBox(height: 15),
          const Text(
            'No budgets yet',
            style: TextStyle(
              color: navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create your first budget to start tracking your spending.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _saving ? null : () => _showBudgetDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Create Your First Budget'),
            style: ElevatedButton.styleFrom(
              backgroundColor: navy,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
