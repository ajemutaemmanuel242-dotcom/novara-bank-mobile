import 'package:flutter/material.dart';
import '../network/api_service.dart';

class SavingsScreen extends StatefulWidget {
  final String token;

  const SavingsScreen({
    super.key,
    required this.token,
  });

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  static const Color navy = Color(0xFF102B55);
  static const Color blue = Color(0xFF2457A7);
  static const Color background = Color(0xFFF5F7FB);

  String selectedTab = 'My savings';

  bool _loading = true;
  bool _creating = false;
  bool _processingMovement = false;

  String? _error;

  List<Map<String, dynamic>> savingsPlans = [];
  List<Map<String, dynamic>> automaticPlans = [];

  double get totalSavings {
    return savingsPlans.fold<double>(
      0,
      (total, plan) => total + _number(plan['saved_amount']),
    );
  }

  int get activePlans {
    return savingsPlans.where((plan) {
      return plan['status']?.toString().toLowerCase() == 'active';
    }).length;
  }

  @override
  void initState() {
    super.initState();
    _loadSavings();
  }

  // ============================================================
  // LOAD SAVINGS FROM BACKEND
  // ============================================================

  Future<void> _loadSavings() async {
    if (widget.token.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Your login session is missing. Please log in again.';
      });
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final results = await Future.wait([
        ApiService.getSavings(token: widget.token),
        ApiService.getAutomaticSavings(token: widget.token),
      ]);

      final savingsData = results[0]['savings'];
      final automaticData = results[1]['automaticSavings'];

      if (!mounted) return;

      setState(() {
        savingsPlans = savingsData is List
            ? savingsData
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : [];

        automaticPlans = automaticData is List
            ? automaticData
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : [];

        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  // ============================================================
  // SAVINGS DEPOSIT AND WITHDRAWAL
  // ============================================================

  Future<void> _showSavingsMovementDialog(
    Map<String, dynamic> plan, {
    required bool isDeposit,
  }) async {
    final savingsId = _integer(plan['id']);

    if (savingsId == null) {
      _showMessage('Invalid savings plan.');
      return;
    }

    if (plan['status']?.toString().toLowerCase() != 'active') {
      _showMessage('This savings plan is not active.');
      return;
    }

    final amountController = TextEditingController();
    final pinController = TextEditingController();

    final savedAmount = _number(plan['saved_amount']);
    final savingsName =
        plan['savings_name']?.toString() ?? 'Savings plan';

    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        String? validationError;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isDeposit
                    ? 'Deposit into savings'
                    : 'Withdraw from savings',
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      savingsName,
                      style: const TextStyle(
                        color: navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF0FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Current savings balance',
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _money(savedAmount),
                            style: const TextStyle(
                              color: navy,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: amountController,
                      autofocus: true,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: '₦ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: 'Transaction PIN',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                    if (validationError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        validationError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      isDeposit
                          ? 'The amount will be deducted from your bank account and added to this savings plan.'
                          : 'The amount will be removed from this savings plan and returned to your bank account.',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final enteredAmount = double.tryParse(
                      amountController.text.trim(),
                    );

                    final pin = pinController.text.trim();

                    if (enteredAmount == null ||
                        !enteredAmount.isFinite ||
                        enteredAmount <= 0) {
                      setDialogState(() {
                        validationError = 'Enter a valid amount.';
                      });
                      return;
                    }

                    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
                      setDialogState(() {
                        validationError =
                            'Enter your four-digit transaction PIN.';
                      });
                      return;
                    }

                    if (!isDeposit && enteredAmount > savedAmount) {
                      setDialogState(() {
                        validationError =
                            'You cannot withdraw more than your savings balance.';
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, enteredAmount);
                  },
                  child: const Text('Continue'),
                ),
              ],
            );
          },
        );
      },
    );

    final pin = pinController.text.trim();

    amountController.dispose();
    pinController.dispose();

    if (amount == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            isDeposit ? 'Confirm savings deposit' : 'Confirm withdrawal',
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            '${isDeposit ? 'Deposit' : 'Withdraw'} '
            '${_money(amount)} ${isDeposit ? 'into' : 'from'} '
            '$savingsName?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Go back'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _processSavingsMovement(
      savingsId: savingsId,
      amount: amount,
      pin: pin,
      isDeposit: isDeposit,
    );
  }

  Future<void> _processSavingsMovement({
    required int savingsId,
    required double amount,
    required String pin,
    required bool isDeposit,
  }) async {
    if (_processingMovement) return;

    setState(() {
      _processingMovement = true;
    });

    try {
      final response = isDeposit
          ? await ApiService.depositSavings(
              token: widget.token,
              savingsId: savingsId,
              amount: amount,
              pin: pin,
            )
          : await ApiService.withdrawSavings(
              token: widget.token,
              savingsId: savingsId,
              amount: amount,
              pin: pin,
            );

      if (!mounted) return;

      _showMessage(
        response['message']?.toString() ??
            (isDeposit
                ? 'Savings deposit successful.'
                : 'Savings withdrawal successful.'),
      );

      await _loadSavings();
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _processingMovement = false;
        });
      }
    }
  }

  // ============================================================
  // CREATE SAVINGS PLAN
  // ============================================================

  Future<void> _showCreateSavingsDialog({
    String initialType = 'flexible',
  }) async {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    final durationController = TextEditingController();

    String savingsType = initialType;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create savings plan'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Savings name',
                        hintText: 'e.g. New laptop',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: savingsType,
                      decoration: const InputDecoration(
                        labelText: 'Savings type',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'flexible',
                          child: Text('Flexible savings'),
                        ),
                        DropdownMenuItem(
                          value: 'fixed',
                          child: Text('Fixed savings'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            savingsType = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: targetController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Savings target (optional)',
                        prefixText: '₦ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duration in days',
                        hintText: 'e.g. 90',
                        helperText:
                            'Choose between 1 and 3650 days.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _creating
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          final targetText =
                              targetController.text.trim();

                          if (name.isEmpty) {
                            _showMessage(
                              'Enter a name for your savings plan.',
                            );
                            return;
                          }

                          double? target;

                          if (targetText.isNotEmpty) {
                            target = double.tryParse(targetText);

                            if (target == null ||
                                !target.isFinite ||
                                target <= 0) {
                              _showMessage(
                                'Enter a valid savings target.',
                              );
                              return;
                            }
                          }

                          final duration = int.tryParse(
                            durationController.text.trim(),
                          );

                          if (duration == null ||
                              duration < 1 ||
                              duration > 3650) {
                            _showMessage(
                              'Enter a duration between 1 and 3650 days.',
                            );
                            return;
                          }

                          Navigator.pop(dialogContext);

                          await _createSavings(
                            name: name,
                            type: savingsType,
                            target: target,
                            duration: duration,
                          );
                        },
                  child: const Text('Create plan'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    targetController.dispose();
    durationController.dispose();
  }

  Future<void> _createSavings({
    required String name,
    required String type,
    double? target,
    int? duration,
  }) async {
    setState(() {
      _creating = true;
    });

    try {
      final response = await ApiService.createSavings(
        token: widget.token,
        savingsName: name,
        savingsType: type,
        targetAmount: target,
        durationDays: duration,
      );

      if (!mounted) return;

      setState(() {
        _creating = false;
      });

      _showMessage(
        response['message']?.toString() ??
            'Savings plan created successfully.',
      );

      await _loadSavings();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _creating = false;
      });

      _showMessage(_errorMessage(error));
    }
  }

  // ============================================================
  // CREATE AUTOMATIC SAVINGS
  // ============================================================

  Future<void> _showAutomaticSavingsDialog() async {
    if (savingsPlans.isEmpty) {
      _showMessage(
        'Create a savings plan before setting up automatic savings.',
      );
      return;
    }

    final eligiblePlans = savingsPlans.where((plan) {
      return plan['status']?.toString().toLowerCase() == 'active';
    }).toList();

    if (eligiblePlans.isEmpty) {
      _showMessage('You do not have an active savings plan.');
      return;
    }

    final amountController = TextEditingController();
    final pinController = TextEditingController();

    int? selectedSavingsId = _integer(eligiblePlans.first['id']);
    String frequency = 'weekly';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Set up automatic savings'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: selectedSavingsId,
                      decoration: const InputDecoration(
                        labelText: 'Savings plan',
                        border: OutlineInputBorder(),
                      ),
                      items: eligiblePlans.map((plan) {
                        final id = _integer(plan['id']);

                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(
                            plan['savings_name']?.toString() ??
                                'Savings plan',
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSavingsId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Contribution amount',
                        prefixText: '₦ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: frequency,
                      decoration: const InputDecoration(
                        labelText: 'Frequency',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'daily',
                          child: Text('Daily'),
                        ),
                        DropdownMenuItem(
                          value: 'weekly',
                          child: Text('Weekly'),
                        ),
                        DropdownMenuItem(
                          value: 'monthly',
                          child: Text('Monthly'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            frequency = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: 'Transaction PIN',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final amount = double.tryParse(
                      amountController.text.trim(),
                    );
                    final pin = pinController.text.trim();

                    if (selectedSavingsId == null) {
                      _showMessage('Select a savings plan.');
                      return;
                    }

                    if (amount == null ||
                        !amount.isFinite ||
                        amount <= 0) {
                      _showMessage(
                        'Enter a valid contribution amount.',
                      );
                      return;
                    }

                    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
                      _showMessage(
                        'Enter your four-digit transaction PIN.',
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await _createAutomaticSavings(
                      savingsId: selectedSavingsId!,
                      amount: amount,
                      frequency: frequency,
                      pin: pin,
                    );
                  },
                  child: const Text('Create schedule'),
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();
    pinController.dispose();
  }

  Future<void> _createAutomaticSavings({
    required int savingsId,
    required double amount,
    required String frequency,
    required String pin,
  }) async {
    try {
      final response = await ApiService.createAutomaticSavings(
        token: widget.token,
        savingsId: savingsId,
        amount: amount,
        frequency: frequency,
        pin: pin,
      );

      if (!mounted) return;

      _showMessage(
        response['message']?.toString() ??
            'Automatic savings created successfully.',
      );

      await _loadSavings();
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorMessage(error));
    }
  }

  // ============================================================
  // PAUSE, RESUME OR CANCEL AUTOMATIC SAVINGS
  // ============================================================

  Future<void> _changeAutomaticStatus(
    Map<String, dynamic> plan,
    String newStatus,
  ) async {
    final id = _integer(plan['id']);

    if (id == null) {
      _showMessage('Invalid automatic savings plan.');
      return;
    }

    final pinController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            newStatus == 'paused'
                ? 'Pause automatic savings'
                : newStatus == 'cancelled'
                    ? 'Cancel automatic savings'
                    : 'Resume automatic savings',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                newStatus == 'paused'
                    ? 'Your scheduled contributions will be paused.'
                    : newStatus == 'cancelled'
                        ? 'This schedule will be cancelled permanently.'
                        : 'Your scheduled contributions will resume.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Transaction PIN',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Back'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    newStatus == 'cancelled' ? Colors.red : navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (!RegExp(r'^\d{4}$')
                    .hasMatch(pinController.text.trim())) {
                  _showMessage(
                    'Enter your four-digit transaction PIN.',
                  );
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    final pin = pinController.text.trim();
    pinController.dispose();

    if (confirmed != true || !mounted) return;

    try {
      final response =
          await ApiService.updateAutomaticSavingsStatus(
        token: widget.token,
        automaticSavingsId: id,
        status: newStatus,
        pin: pin,
      );

      if (!mounted) return;

      _showMessage(
        response['message']?.toString() ??
            'Automatic savings updated successfully.',
      );

      await _loadSavings();
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorMessage(error));
    }
  }

  // ============================================================
  // SAVINGS HISTORY
  // ============================================================

  Future<void> _showSavingsHistory(
    Map<String, dynamic> plan,
  ) async {
    final savingsId = _integer(plan['id']);

    if (savingsId == null) {
      _showMessage('Invalid savings plan.');
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: navy),
      ),
    );

    try {
      final response = await ApiService.getSavingsHistory(
        token: widget.token,
        savingsId: savingsId,
      );

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      final data = response['transactions'];

      final transactions = data is List
          ? data
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : <Map<String, dynamic>>[];

      final totalDeposits = transactions.fold<double>(
        0,
        (total, transaction) {
          return _historyType(transaction) == 'deposit'
              ? total + _number(transaction['amount'])
              : total;
        },
      );

      final totalWithdrawals = transactions.fold<double>(
        0,
        (total, transaction) {
          return _historyType(transaction) == 'withdrawal'
              ? total + _number(transaction['amount'])
              : total;
        },
      );

      String selectedFilter = 'All';

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(26),
          ),
        ),
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              final filteredTransactions = transactions.where(
                (transaction) {
                  if (selectedFilter == 'All') return true;

                  final type = _historyType(transaction);

                  return selectedFilter == 'Deposits'
                      ? type == 'deposit'
                      : type == 'withdrawal';
                },
              ).toList();

              return SafeArea(
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.85,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          20,
                          12,
                          16,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Savings history',
                                    style: TextStyle(
                                      color: navy,
                                      fontSize: 21,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    plan['savings_name']?.toString() ??
                                        'Savings plan',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                              },
                              icon: const Icon(
                                Icons.close,
                                color: navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: _historySummaryCard(
                                title: 'Total deposited',
                                amount: totalDeposits,
                                icon: Icons.arrow_downward,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _historySummaryCard(
                                title: 'Total withdrawn',
                                amount: totalWithdrawals,
                                icon: Icons.arrow_upward,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        child: Row(
                          children: [
                            _historyFilter(
                              label: 'All',
                              selected: selectedFilter == 'All',
                              onTap: () {
                                setSheetState(() {
                                  selectedFilter = 'All';
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            _historyFilter(
                              label: 'Deposits',
                              selected: selectedFilter == 'Deposits',
                              onTap: () {
                                setSheetState(() {
                                  selectedFilter = 'Deposits';
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            _historyFilter(
                              label: 'Withdrawals',
                              selected:
                                  selectedFilter == 'Withdrawals',
                              onTap: () {
                                setSheetState(() {
                                  selectedFilter = 'Withdrawals';
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      Expanded(
                        child: filteredTransactions.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        size: 55,
                                        color: Colors.grey.shade400,
                                      ),
                                      const SizedBox(height: 14),
                                      const Text(
                                        'No transactions found',
                                        style: TextStyle(
                                          color: navy,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        selectedFilter == 'All'
                                            ? 'Your savings transactions will appear here.'
                                            : 'There are no ${selectedFilter.toLowerCase()} for this savings plan.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: filteredTransactions.length,
                                separatorBuilder: (_, index) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  return _historyTransactionCard(
                                    filteredTransactions[index],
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
    } catch (error) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      _showMessage(_errorMessage(error));
    }
  }

  // ============================================================
  // HISTORY SUMMARY CARD
  // ============================================================

  Widget _historySummaryCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: color.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _money(amount),
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HISTORY FILTER BUTTON
  // ============================================================

  Widget _historyFilter({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? navy : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? navy : const Color(0xFFE1E6EF),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : navy,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // INDIVIDUAL HISTORY TRANSACTION CARD
  // ============================================================

  Widget _historyTransactionCard(
    Map<String, dynamic> transaction,
  ) {
    final type = _historyType(transaction);
    final amount = _number(transaction['amount']);

    final status =
        transaction['status']?.toString() ?? 'unknown';

    final normalizedStatus = status.toLowerCase();

    final isSuccessful = normalizedStatus == 'completed' ||
        normalizedStatus == 'successful';

    final isPending = normalizedStatus == 'pending' ||
        normalizedStatus == 'processing';

    final isFailed = normalizedStatus == 'failed' ||
        normalizedStatus == 'reversed' ||
        normalizedStatus == 'cancelled';

    final isDeposit = type == 'deposit';
    final isWithdrawal = type == 'withdrawal';

    final Color transactionColor = isFailed
        ? Colors.red
        : isPending
            ? Colors.orange
            : isSuccessful
                ? (isDeposit ? Colors.green : Colors.red)
                : Colors.grey;

    final IconData transactionIcon = isDeposit
        ? Icons.arrow_downward
        : isWithdrawal
            ? Icons.arrow_upward
            : Icons.receipt_long;

    final title = isDeposit
        ? 'Savings deposit'
        : isWithdrawal
            ? 'Savings withdrawal'
            : _formatLabel(
                transaction['transaction_type']?.toString() ??
                    'Savings transaction',
              );

    final reference =
        transaction['reference']?.toString() ??
            transaction['transaction_reference']?.toString() ??
            'Not available';

    final description =
        transaction['description']?.toString() ?? '';

    final amountPrefix = isSuccessful
        ? (isDeposit ? '+' : isWithdrawal ? '-' : '')
        : '';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE7EBF2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor:
                    transactionColor.withValues(alpha: 0.10),
                child: Icon(
                  transactionIcon,
                  color: transactionColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(transaction['created_at']),
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$amountPrefix${_money(amount)}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: transactionColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              description,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 13),
          const Divider(height: 1),
          const SizedBox(height: 12),
          const Text(
            'TRANSACTION REFERENCE',
            style: TextStyle(
              color: Colors.black45,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(
            reference,
            style: const TextStyle(
              color: navy,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Transaction status',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 11,
                ),
              ),
              const Spacer(),
              _historyStatusBadge(status),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HISTORY TRANSACTION TYPE
  // ============================================================

  String _historyType(Map<String, dynamic> transaction) {
    final type =
        transaction['transaction_type']?.toString().toLowerCase() ??
            '';

    if (type.contains('deposit')) return 'deposit';

    if (type.contains('withdraw')) return 'withdrawal';

    return 'other';
  }

  // ============================================================
  // HISTORY STATUS BADGE
  // ============================================================

  Widget _historyStatusBadge(String status) {
    final normalized = status.toLowerCase();

    final Color color = normalized == 'completed' ||
            normalized == 'successful'
        ? Colors.green
        : normalized == 'pending' ||
                normalized == 'processing'
            ? Colors.orange
            : normalized == 'failed' ||
                    normalized == 'reversed' ||
                    normalized == 'cancelled'
                ? Colors.red
                : Colors.grey;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _formatLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ============================================================
  // HISTORY DATE AND TIME
  // ============================================================

  String _formatDateTime(dynamic value) {
    if (value == null) return 'Date not available';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Date not available';

    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year;

    final hour = localDate.hour % 12 == 0
        ? 12
        : localDate.hour % 12;

    final minute = localDate.minute.toString().padLeft(2, '0');

    final period = localDate.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year • $hour:$minute $period';
  }

  // ============================================================
  // MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: const Text(
          'My Savings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh savings',
            onPressed: _loading ? null : _loadSavings,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: navy),
            )
          : _error != null
              ? _errorView()
              : RefreshIndicator(
                  onRefresh: _loadSavings,
                  color: navy,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _balanceCard(),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: _quickAction(
                              Icons.add_circle_outline,
                              'Create savings',
                              () => _showCreateSavingsDialog(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _quickAction(
                              Icons.autorenew,
                              'Auto save',
                              _showAutomaticSavingsDialog,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Savings that fit your life',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Manage your savings plans and scheduled contributions.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _tab('My savings'),
                          const SizedBox(width: 10),
                          _tab('Explore'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (selectedTab == 'Explore') ...[
                        _productCard(
                          title: 'Flexible Savings',
                          description:
                              'Create a flexible savings plan and choose how many days you want to save.',
                          icon: Icons.account_balance_wallet_outlined,
                          tag: 'FLEXIBLE',
                          onTap: () {
                            _showCreateSavingsDialog(
                              initialType: 'flexible',
                            );
                          },
                        ),
                        _productCard(
                          title: 'Fixed Savings',
                          description:
                              'Choose a fixed savings term between 1 and 3650 days.',
                          icon: Icons.lock_clock_outlined,
                          tag: 'FIXED',
                          onTap: () {
                            _showCreateSavingsDialog(
                              initialType: 'fixed',
                            );
                          },
                        ),
                        _productCard(
                          title: 'Automatic Savings',
                          description:
                              'Schedule daily, weekly or monthly contributions.',
                          icon: Icons.autorenew,
                          tag: 'AUTOMATED',
                          onTap: _showAutomaticSavingsDialog,
                        ),
                      ] else ...[
                        _buildSavingsList(),
                        const SizedBox(height: 20),
                        _buildAutomaticSavingsList(),
                      ],
                      const SizedBox(height: 20),
                      const Text(
                        'Savings terms, withdrawal restrictions and any returns '
                        'depend on the selected product. Review the terms before '
                        'depositing money.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  // ============================================================
  // ERROR VIEW
  // ============================================================

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: blue,
              size: 52,
            ),
            const SizedBox(height: 14),
            const Text(
              'Unable to load savings',
              style: TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _loadSavings,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BALANCE CARD
  // ============================================================

  Widget _balanceCard() {
    return Container(
      padding: const EdgeInsets.all(24),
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
          const Text(
            'Total savings balance',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 10),
          Text(
            _money(totalSavings),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Icon(
                Icons.savings_outlined,
                color: Colors.white70,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Active savings plans',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              Text(
                '$activePlans',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUICK ACTION
  // ============================================================

  Widget _quickAction(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            border: Border.all(
              color: const Color(0xFFE6EAF1),
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(icon, color: navy, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TABS
  // ============================================================

  Widget _tab(String label) {
    final active = selectedTab == label;

    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            selectedTab = label;
          });
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: active ? navy : Colors.white,
          foregroundColor: active ? Colors.white : navy,
          side: BorderSide(
            color: active ? navy : Colors.black12,
          ),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(label),
      ),
    );
  }

  // ============================================================
  // SAVINGS LIST
  // ============================================================

  Widget _buildSavingsList() {
    if (savingsPlans.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFE6EAF1),
          ),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.savings_outlined,
              size: 48,
              color: blue,
            ),
            const SizedBox(height: 12),
            const Text(
              'Start your savings journey',
              style: TextStyle(
                color: navy,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You do not have any savings plans yet. Create your first plan to get started.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => _showCreateSavingsDialog(),
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              child: const Text('Create savings plan'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: savingsPlans.map((plan) {
        final id = _integer(plan['id']);
        final name =
            plan['savings_name']?.toString() ?? 'Savings plan';
        final type =
            plan['savings_type']?.toString() ?? 'flexible';
        final status =
            plan['status']?.toString() ?? 'unknown';
        final saved = _number(plan['saved_amount']);
        final target = _number(plan['target_amount']);
        final interestRate = _number(plan['interest_rate']);

        final remaining = target > saved ? target - saved : 0.0;
        final startDate = plan['start_date'];
        final maturityDate = plan['maturity_date'];
        final durationDays = _integer(plan['duration_days']);

        final isActive = status.toLowerCase() == 'active';

        final progress = target > 0
            ? (saved / target).clamp(0.0, 1.0)
            : 0.0;

        return Card(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(
              color: Color(0xFFE6EAF1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFEAF0FA),
                      child: Icon(
                        Icons.savings_outlined,
                        color: navy,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _statusBadge(status),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Saved amount',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _money(saved),
                  style: const TextStyle(
                    color: navy,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                if (target > 0) ...[
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Savings target',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        _money(target),
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(10),
                    backgroundColor: const Color(0xFFE6EAF1),
                    color: progress >= 1 ? Colors.green : blue,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(progress * 100).toStringAsFixed(1)}% of target',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ] else
                  const Text(
                    'No savings target set',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE6EAF1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (target > 0) ...[
                        const Text(
                          'AMOUNT REMAINING',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          remaining <= 0
                              ? 'Target reached'
                              : _money(remaining),
                          style: TextStyle(
                            color: remaining <= 0
                                ? Colors.green
                                : navy,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _detailRow(
                        'Started',
                        _formatDate(startDate),
                      ),
                      const SizedBox(height: 7),
                      _detailRow(
                        'Maturity date',
                        maturityDate == null
                            ? 'Not available'
                            : _formatDate(maturityDate),
                      ),
                      const SizedBox(height: 7),
                      _detailRow(
                        'Duration',
                        durationDays == null
                            ? 'Not available'
                            : '$durationDays days',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _smallInfo(
                      _formatLabel(type),
                      Icons.category_outlined,
                    ),
                    _smallInfo(
                      '${interestRate.toStringAsFixed(2)}% interest rate',
                      Icons.trending_up,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: !isActive ||
                                _processingMovement
                            ? null
                            : () => _showSavingsMovementDialog(
                                  plan,
                                  isDeposit: true,
                                ),
                        icon: const Icon(
                          Icons.add_circle_outline,
                          size: 18,
                        ),
                        label: const Text('Deposit'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: !isActive ||
                                _processingMovement ||
                                saved <= 0
                            ? null
                            : () => _showSavingsMovementDialog(
                                  plan,
                                  isDeposit: false,
                                ),
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          size: 18,
                        ),
                        label: const Text('Withdraw'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: navy,
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: id == null
                            ? null
                            : () => _showSavingsHistory(plan),
                        icon: const Icon(
                          Icons.history,
                          size: 18,
                        ),
                        label: const Text('History'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isActive
                            ? _showAutomaticSavingsDialog
                            : null,
                        icon: const Icon(
                          Icons.autorenew,
                          size: 18,
                        ),
                        label: const Text('Auto save'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: navy,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ============================================================
  // AUTOMATIC SAVINGS LIST
  // ============================================================

  Widget _buildAutomaticSavingsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text(
          'Automatic savings',
          style: TextStyle(
            color: navy,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (automaticPlans.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE6EAF1),
              ),
            ),
            child: const Text(
              'You have no automatic savings schedules.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          )
        else
          ...automaticPlans.map((plan) {
            final status =
                plan['status']?.toString() ?? 'unknown';

            final id = _integer(plan['id']);
            final amount = _number(plan['amount']);

            final isCancelled =
                status.toLowerCase() == 'cancelled';

            return Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(
                  color: Color(0xFFE6EAF1),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.autorenew,
                          color: blue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            plan['savings_name']?.toString() ??
                                'Automatic savings',
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        _statusBadge(status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_money(amount)} • '
                      '${_formatLabel(plan['frequency']?.toString() ?? '')}',
                      style: const TextStyle(
                        color: navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _detailRow(
                      'Last successful contribution',
                      plan['last_run_at'] == null
                          ? 'No successful contribution yet'
                          : _formatDateTime(plan['last_run_at']),
                    ),
                    const SizedBox(height: 7),
                    _detailRow(
                      'Next scheduled contribution',
                      _formatDateTime(plan['next_run_at']),
                    ),
                    if (_integer(plan['failure_count']) != null &&
                        _integer(plan['failure_count'])! > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Failed contributions: ${plan['failure_count']}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (!isCancelled && id != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              _changeAutomaticStatus(
                                plan,
                                status.toLowerCase() == 'paused'
                                    ? 'active'
                                    : 'paused',
                              );
                            },
                            child: Text(
                              status.toLowerCase() == 'paused'
                                  ? 'Resume'
                                  : 'Pause',
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _changeAutomaticStatus(
                                plan,
                                'cancelled',
                              );
                            },
                            child: const Text(
                              'Cancel schedule',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // ============================================================
  // EXPLORE PRODUCT CARD
  // ============================================================

  Widget _productCard({
    required String title,
    required String description,
    required IconData icon,
    required String tag,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: Color(0xFFE6EAF1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFEAF0FA),
                  child: Icon(icon, color: navy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(description),
            const SizedBox(height: 10),
            Text(
              tag,
              style: const TextStyle(
                color: blue,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Get started'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _statusBadge(String status) {
    final normalized = status.toLowerCase();

    final Color color = normalized == 'active'
        ? Colors.green
        : normalized == 'paused'
            ? Colors.orange
            : normalized == 'completed'
                ? Colors.green
                : normalized == 'failed' ||
                        normalized == 'cancelled' ||
                        normalized == 'reversed' ||
                        normalized == 'overdue'
                    ? Colors.red
                    : Colors.grey;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _formatLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ============================================================
  // SMALL UI HELPERS
  // ============================================================

  Widget _smallInfo(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: blue),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: navy,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DATA HELPERS
  // ============================================================

  double _number(dynamic value) {
    if (value == null) return 0;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0;
  }

  int? _integer(dynamic value) {
    if (value == null) return null;

    if (value is int) return value;

    if (value is num) return value.toInt();

    return int.tryParse(value.toString());
  }

  String _money(double amount) {
    return '₦${amount.toStringAsFixed(2)}';
  }

  String _formatLabel(String value) {
    if (value.isEmpty) return '';

    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;

          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Not scheduled';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Not available';

    final localDate = date.toLocal();

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year}';
  }

  String _errorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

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
}