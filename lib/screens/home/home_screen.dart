import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_service.dart';
import '../cards/cards_screen.dart';
import '../features/transaction_history_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;

  const HomeScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _tabRoutes = [
    '/home',
    '/transactions',
    '/cards',
    '/profile',
  ];

  bool _balanceVisible = true;
  late int _selectedIndex;

  bool _loadingAccount = true;
  String? _accountError;
  bool _routeArgumentsRead = false;

  String? _token;

  String _customerName = '';
  String _customerEmail = '';
  String _accountNumber = '';
  String _accountType = 'Bank Account';
  String _currency = 'NGN';

  int? _accountId;
  double? _availableBalance;

  static const Color navy = Color(0xFF071426);
  static const Color gold = Color(0xFFD6B36A);
  static const Color background = Color(0xFFF5F7FA);
  static const Color muted = Color(0xFF7A8494);

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialIndex.clamp(
      0,
      _tabRoutes.length - 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_routeArgumentsRead) return;

    _routeArgumentsRead = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;

    if (arguments is Map) {
      final receivedToken = arguments['token'];

      if (receivedToken is String &&
          receivedToken.trim().isNotEmpty) {
        _token = receivedToken.trim();

        final user = arguments['user'];

        if (user is Map) {
          _customerName =
              (user['fullName'] ?? '').toString();

          _customerEmail =
              (user['email'] ?? '').toString().trim();
        }

        final account = arguments['account'];

        if (account is Map) {
          _applyAccountSnapshot(account);
          return;
        }

        _loadAccount();
        return;
      }
    }

    setState(() {
      _loadingAccount = false;
      _accountError =
          'Your login session was not found. Please log in again.';
    });
  }

  void _applyAccountSnapshot(Map account) {
    final rawId = account['id'];
    final rawBalance = account['availableBalance'];

    _accountId = rawId is num
        ? rawId.toInt()
        : int.tryParse('$rawId');

    _accountNumber =
        (account['accountNumber'] ?? '').toString();

    _accountType =
        (account['accountType'] ?? 'Bank Account').toString();

    _currency =
        (account['currency'] ?? 'NGN').toString().trim();

    _availableBalance = rawBalance is num
        ? rawBalance.toDouble()
        : double.tryParse('$rawBalance');

    _loadingAccount = false;
    _accountError = null;
  }

  Future<void> _loadAccount() async {
    final token = _token;

    if (token == null || token.trim().isEmpty) {
      if (!mounted) return;

      setState(() {
        _loadingAccount = false;
        _accountError =
            'Your login session is missing. Please log in again.';
      });

      return;
    }

    setState(() {
      _loadingAccount = true;
      _accountError = null;
    });

    try {
      final response = await ApiService.getMyAccount(
        token: token,
      );

      if (!mounted) return;

      final userData = response['user'];
      final accountData = response['account'];

      if (userData is! Map || accountData is! Map) {
        throw Exception(
          'The server returned incomplete account details.',
        );
      }

      final rawBalance = accountData['availableBalance'];

      final balance = rawBalance is num
          ? rawBalance.toDouble()
          : double.tryParse(rawBalance.toString());

      if (balance == null) {
        throw Exception(
          'The account balance returned by the server is invalid.',
        );
      }

      final rawAccountId =
          accountData['id'] ?? accountData['accountId'];

      final accountId = rawAccountId is num
          ? rawAccountId.toInt()
          : int.tryParse(rawAccountId?.toString() ?? '');

      setState(() {
        final serverName =
            (userData['fullName'] ?? '').toString().trim();

        if (serverName.isNotEmpty) {
          _customerName = serverName;
        }

        final serverEmail =
            (userData['email'] ?? '').toString().trim();

        if (serverEmail.isNotEmpty) {
          _customerEmail = serverEmail;
        }

        _accountId = accountId;

        _accountNumber =
            (accountData['accountNumber'] ?? '').toString();

        _accountType =
            (accountData['accountType'] ?? 'Bank Account').toString();

        _currency =
            (accountData['currency'] ?? 'NGN').toString().trim();

        _availableBalance = balance;
        _loadingAccount = false;
        _accountError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingAccount = false;
        _accountError =
            error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _formatAmount(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');

    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );

    return '$whole.${parts[1]}';
  }

  Future<void> _copyAccountNumber() async {
    final accountNumber = _accountNumber.trim();

    if (accountNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account number is not available yet.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      await Clipboard.setData(
        ClipboardData(text: accountNumber),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account number copied successfully!'),
          backgroundColor: Color(0xFF145C42),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to copy account number.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  String get _currencySymbol {
    switch (_currency.toUpperCase()) {
      case 'NGN':
        return '₦';
      case 'USD':
        return r'$';
      case 'GBP':
        return '£';
      case 'EUR':
        return '€';
      default:
        return '$_currency ';
    }
  }

  String get _greetingName {
    final name = _customerName.trim();

    if (name.isEmpty) return 'Welcome back';

    return 'Welcome, ${name.split(RegExp(r'\s+')).first}';
  }

  Map<String, dynamic> _buildRouteArguments() {
    return {
      'token': _token,
      'user': {
        'fullName': _customerName,
        'email': _customerEmail,
      },
      'account': {
        'id': _accountId,
        'accountNumber': _accountNumber,
        'accountType': _accountType,
        'currency': _currency,
        'availableBalance': _availableBalance,
      },
    };
  }

  bool _hasSession() {
    if (_token != null && _token!.trim().isNotEmpty) {
      return true;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Your login session is missing. Please log in again.',
        ),
        backgroundColor: Colors.redAccent,
      ),
    );

    return false;
  }

  void _onNavigationTap(int index) {
    if (!mounted || index == _selectedIndex) return;

    if (!_hasSession()) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        settings: RouteSettings(
          name: _tabRoutes[index],
          arguments: _buildRouteArguments(),
        ),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) {
          return HomeScreen(initialIndex: index);
        },
      ),
    );
  }

  Future<void> _openAndRefresh(String route) async {
    if (!_hasSession()) return;

    await Navigator.pushNamed(
      context,
      route,
      arguments: _buildRouteArguments(),
    );

    if (!mounted) return;

    await _loadAccount();
  }

  void _openWithdrawal() {
    _openAndRefresh('/withdrawal');
  }

  void _openDeposit() {
    _openAndRefresh('/deposit');
  }

  void _openTransfer() {
    _openAndRefresh('/transfer');
  }

  void _openService(String route) {
    if (!_hasSession()) return;

    if (route == '/cards') {
      _onNavigationTap(2);
      return;
    }

    _openAndRefresh(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: _buildSelectedPage(),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildSelectedPage() {
    switch (_selectedIndex) {
      case 1:
        return TransactionsScreen(token: _token);

      case 2:
        return CardsScreen(token: _token);

      case 3:
        return ProfileScreen(
          token: _token,
          customerName: _customerName,
          email: _customerEmail,
          accountNumber: _accountNumber,
          accountType: _accountType,
          currency: _currency,
          availableBalance: _availableBalance,
        );

      default:
        return _buildDashboard();
    }
  }

  Widget _buildDashboard() {
    return RefreshIndicator(
      onRefresh: _loadAccount,
      color: navy,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 26),
            _buildBalanceCard(),

            if (_accountError != null) ...[
              const SizedBox(height: 12),
              _buildAccountError(),
            ],

            const SizedBox(height: 24),
            _buildQuickActions(),
            const SizedBox(height: 30),

            _buildSectionHeader(
              'Services',
              'View all',
              () => _openAndRefresh('/services'),
            ),

            const SizedBox(height: 16),
            _buildServices(),
            const SizedBox(height: 30),

            _buildSectionHeader(
              'Recent Transactions',
              'See all',
              () => _onNavigationTap(1),
            ),

            const SizedBox(height: 12),
            _buildTransactions(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: navy,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.account_balance_rounded,
            color: gold,
            size: 27,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NOVARA BANK',
                style: TextStyle(
                  color: navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _greetingName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            if (!_hasSession()) return;

            Navigator.pushNamed(
              context,
              '/notifications',
              arguments: _buildRouteArguments(),
            );
          },
          icon: const Icon(Icons.notifications_none_rounded),
          color: navy,
          iconSize: 27,
        ),

        const SizedBox(width: 4),

        GestureDetector(
          onTap: () => _onNavigationTap(3),
          child: Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFE5EAF1),
              shape: BoxShape.circle,
              border: Border.all(color: gold, width: 1.3),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: navy,
              size: 25,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF102743),
            Color(0xFF071426),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: gold.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Available Balance',
                  style: TextStyle(
                    color: Color(0xFFD7DEE8),
                    fontSize: 13,
                  ),
                ),
              ),

              IconButton(
                onPressed: () {
                  setState(() {
                    _balanceVisible = !_balanceVisible;
                  });
                },
                icon: Icon(
                  _balanceVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: gold,
                  size: 21,
                ),
              ),

              IconButton(
                onPressed: _loadAccount,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: gold,
                  size: 21,
                ),
              ),
            ],
          ),

          const SizedBox(height: 5),

          if (_loadingAccount)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: gold,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Loading account balance...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                Text(
                  _currencySymbol,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    _balanceVisible
                        ? _availableBalance == null
                            ? 'Unavailable'
                            : _formatAmount(_availableBalance!)
                        : '••••••••',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),

          const SizedBox(height: 23),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: gold,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _accountType,
                      style: const TextStyle(
                        color: Color(0xFFD7DEE8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _accountNumber.isEmpty
                                ? _loadingAccount
                                    ? 'Loading account number...'
                                    : 'Account number unavailable'
                                : 'Account number: $_accountNumber',
                            style: const TextStyle(
                              color: Color(0xFFB6C2D2),
                              fontSize: 11,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),

                        if (_accountNumber.isNotEmpty)
                          InkWell(
                            onTap: _copyAccountNumber,
                            borderRadius: BorderRadius.circular(8),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                Icons.copy_rounded,
                                color: gold,
                                size: 17,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _currency,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccountError() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFFD4CA),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFB93825),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _accountError!,
              style: const TextStyle(
                color: Color(0xFF8D2E20),
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: _loadAccount,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickAction(
            icon: Icons.add_circle_outline_rounded,
            label: 'Deposit',
            onTap: _openDeposit,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _quickAction(
            icon: Icons.swap_horiz_rounded,
            label: 'Transfer',
            onTap: _openTransfer,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _quickAction(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Withdraw',
            onTap: _openWithdrawal,
          ),
        ),
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 17,
            horizontal: 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: const Color(0xFFE8ECF2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: navy, size: 22),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: navy,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String action,
    VoidCallback onTap,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            action,
            style: const TextStyle(
              color: Color(0xFF8A6A2F),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServices() {
    final services = [
      {
        'label': 'Airtime',
        'icon': Icons.phone_android_rounded,
        'route': '/airtime',
      },
      {
        'label': 'Data',
        'icon': Icons.wifi_rounded,
        'route': '/data',
      },
      {
        'label': 'Pay Bills',
        'icon': Icons.receipt_long_rounded,
        'route': '/pay-bills',
      },
      {
        'label': 'Savings',
        'icon': Icons.savings_outlined,
        'route': '/savings',
      },
      {
        'label': 'Accounts',
        'icon': Icons.account_balance_outlined,
        'route': '/accounts',
      },
      {
        'label': 'Budget',
        'icon': Icons.pie_chart_outline_rounded,
        'route': '/budget',
      },
      {
        'label': 'Statement',
        'icon': Icons.description_outlined,
        'route': '/statement',
      },
      {
        'label': 'Cards',
        'icon': Icons.credit_card_outlined,
        'route': '/cards',
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: services.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
        mainAxisExtent: 110,
      ),
      itemBuilder: (context, index) {
        final service = services[index];
        final route = service['route'] as String;

        return InkWell(
          onTap: () => _openService(route),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFE8ECF2),
                  ),
                ),
                child: Icon(
                  service['icon'] as IconData,
                  color: navy,
                  size: 25,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                service['label'] as String,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: Color(0xFF354052),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE8ECF2),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: muted,
            size: 35,
          ),
          SizedBox(height: 10),
          Text(
            'Your recent transactions will appear here',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: navy,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Your transactions will be shown once connected to your account.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    const labels = [
      'Home',
      'Transactions',
      'Cards',
      'Profile',
    ];

    const icons = [
      Icons.home_rounded,
      Icons.receipt_long_rounded,
      Icons.credit_card_rounded,
      Icons.person_rounded,
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE8ECF2),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(
            top: 9,
            bottom: 5,
          ),
          child: Row(
            children: List.generate(
              labels.length,
              (index) {
                final selected = _selectedIndex == index;

                return Expanded(
                  child: InkWell(
                    onTap: () => _onNavigationTap(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icons[index],
                            size: 23,
                            color: selected ? navy : muted,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            labels[index],
                            style: TextStyle(
                              color: selected ? navy : muted,
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(
                              milliseconds: 200,
                            ),
                            width: selected ? 18 : 0,
                            height: 3,
                            decoration: BoxDecoration(
                              color: gold,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
