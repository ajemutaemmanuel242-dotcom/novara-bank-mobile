import 'package:flutter/material.dart';

class HelpCentreScreen extends StatelessWidget {
  const HelpCentreScreen({super.key});

  static const Color _primary = Color(0xFF145C42);
  static const Color _background = Color(0xFFF5F7F6);

  static const List<(String, String)> _faqs = [
    (
      'How do I view my account balance?',
      'Your available balance is shown on the Home screen after your account loads.',
    ),
    (
      'How do I set or change my transaction PIN?',
      'Open Profile, select Transaction PIN, then follow the prompts to set or change it.',
    ),
    (
      'Where can I find my recent transactions?',
      'Open Transactions from the bottom navigation to view your recent payments and transfers.',
    ),
    (
      'How do I buy airtime or pay a bill?',
      'Choose Airtime or Pay Bills from Services, enter the requested details, and review them before continuing. Some flows may be in demo mode and will say so before confirming.',
    ),
    (
      'What should I do if I cannot log in?',
      'Use Forgot Password on the login screen to start the password recovery process.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Help Centre',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _primary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: Colors.white,
                  size: 34,
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Find answers to common questions about using Novara Bank.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Frequently asked questions',
            style: TextStyle(
              color: Color(0xFF202923),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          ..._faqs.map(
            (faq) => Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFE7ECE8)),
              ),
              elevation: 0,
              child: ExpansionTile(
                iconColor: _primary,
                collapsedIconColor: const Color(0xFF7B857F),
                title: Text(
                  faq.$1,
                  style: const TextStyle(
                    color: Color(0xFF202923),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      faq.$2,
                      style: const TextStyle(
                        color: Color(0xFF626D66),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F5EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Direct customer-support contact is not configured in this app yet. '
              'For account-specific help, use the official support channel provided by your bank.',
              style: TextStyle(
                color: Color(0xFF247449),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
