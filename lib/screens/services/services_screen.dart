
import 'package:flutter/material.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key, this.token});

  final String? token;

  static const Color _primary = Color(0xFF071426);
  static const Color _background = Color(0xFFF5F7FA);
  static const Color _muted = Color(0xFF7A8494);

  static const List<Map<String, Object>> _services = [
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
      'label': 'Transactions',
      'icon': Icons.swap_horiz_rounded,
      'route': '/transactions',
    },
    {
      'label': 'Cards',
      'icon': Icons.credit_card_outlined,
      'route': '/cards',
    },
    {
      'label': 'Deposit',
      'icon': Icons.add_card_rounded,
      'route': '/deposit',
    },
    {
      'label': 'Withdrawal',
      'icon': Icons.money_off_csred_rounded,
      'route': '/withdrawal',
    },
    {
      'label': 'Transfer',
      'icon': Icons.send_rounded,
      'route': '/transfer',
    },
    {
      'label': 'Statement',
      'icon': Icons.description_outlined,
      'route': '/statement',
    },
  ];

  void _openService(BuildContext context, String route) {
    Navigator.pushNamed(
      context,
      route,
      arguments: {'token': token},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'All Services',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _primary,
        elevation: 0,
        centerTitle: false,
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _services.length,
        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          mainAxisExtent: 118,
        ),
        itemBuilder: (context, index) {
          final service = _services[index];
          final label = service['label']! as String;
          final route = service['route']! as String;
          final serviceIcon = service['icon']! as IconData;

          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () => _openService(context, route),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFE8ECF2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _background,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        serviceIcon,
                        color: _primary,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: _muted,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
