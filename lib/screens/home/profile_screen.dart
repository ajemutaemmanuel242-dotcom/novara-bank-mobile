import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../features/transaction_pin_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String? token;
  final String? customerName;
  final String? email;
  final String? accountNumber;
  final String? accountType;
  final String? currency;
  final double? availableBalance;

  const ProfileScreen({
    super.key,
    this.token,
    this.customerName,
    this.email,
    this.accountNumber,
    this.accountType,
    this.currency,
    this.availableBalance,
  });

  static const Color primaryColor = Color(0xFF145C42);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color textColor = Color(0xFF202936);
  static const Color mutedColor = Color(0xFF7A8494);

  bool get _hasToken => token != null && token!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final displayName = customerName?.trim().isNotEmpty == true
        ? customerName!
        : 'Novara Customer';

    final displayEmail = email?.trim().isNotEmpty == true
        ? email!
        : 'No email available';

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.profile,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _buildProfileHeader(displayName, displayEmail),

          const SizedBox(height: 25),

          _sectionTitle('ACCOUNT'),

          _profileTile(
            icon: Icons.person_outline,
            title: l10n.personalInformation,
            subtitle: 'View your personal information',
            onTap: () {
              _showPersonalInformation(
                context,
                displayName,
                displayEmail,
              );
            },
          ),

          _profileTile(
            icon: Icons.account_balance_outlined,
            title: l10n.accountDetails,
            subtitle: 'View your account information',
            onTap: () {
              _showAccountDetails(context);
            },
          ),

          const SizedBox(height: 22),

          _sectionTitle('PREFERENCES'),

          _profileTile(
            icon: Icons.lock_outline,
            title: 'Transaction PIN',
            subtitle: 'Manage your transaction PIN',
            onTap: () {
              if (!_hasToken) {
                _showLoginMessage(context);
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TransactionPinScreen(
                    token: token!,
                  ),
                ),
              );
            },
          ),

          _profileTile(
            icon: Icons.notifications_none,
            title: l10n.notifications,
            subtitle: 'Manage your notification preferences',
            onTap: () {
              Navigator.pushNamed(
                context,
                '/notifications',
                arguments: {'token': token},
              );
            },
          ),

          _profileTile(
            icon: Icons.settings_outlined,
            title: l10n.settings,
            subtitle: 'Manage your password, security and preferences',
            onTap: () {
              if (!_hasToken) {
                _showLoginMessage(context);
                return;
              }

              Navigator.pushNamed(
                context,
                '/settings',
                arguments: {'token': token},
              );
            },
          ),

          _profileTile(
            icon: Icons.language_outlined,
            title: l10n.language,
            subtitle: 'Choose your preferred language',
            onTap: () {
              Navigator.pushNamed(context, '/language');
            },
          ),

          const SizedBox(height: 22),

          _sectionTitle('SUPPORT'),

          _profileTile(
            icon: Icons.help_outline,
            title: l10n.helpCentre,
            subtitle: 'Get help and support',
            onTap: () {
              Navigator.pushNamed(context, '/help-centre');
            },
          ),

          _profileTile(
            icon: Icons.info_outline,
            title: 'About Novara Bank',
            subtitle: 'Learn more about Novara Bank',
            onTap: () {
              _showAbout(context);
            },
          ),

          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                _confirmLogout(context);
              },
              icon: const Icon(
                Icons.logout,
                color: Colors.red,
              ),
              label: Text(
                l10n.logout,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 30),

          const Center(
            child: Text(
              'NOVARA BANK',
              style: TextStyle(
                color: mutedColor,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),

          const SizedBox(height: 6),

          const Center(
            child: Text(
              'Banking Without Boundaries',
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ============================================================
  // PROFILE HEADER
  // ============================================================

  Widget _buildProfileHeader(String name, String userEmail) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'N',
              style: const TextStyle(
                color: primaryColor,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  userEmail,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          const Icon(
            Icons.verified_user_outlined,
            color: Colors.white,
            size: 24,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: mutedColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  // ============================================================
  // PROFILE TILE
  // ============================================================

  Widget _profileTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: primaryColor,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: textColor,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: mutedColor,
            fontSize: 12,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: mutedColor,
        ),
        onTap: onTap,
      ),
    );
  }

  // ============================================================
  // PERSONAL INFORMATION
  // ============================================================

  void _showPersonalInformation(
    BuildContext context,
    String name,
    String userEmail,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.personalInformation,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              _detailRow('Name', name),

              _detailRow('Email', userEmail),

              const SizedBox(height: 15),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // ACCOUNT DETAILS
  // ============================================================

  void _showAccountDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Account Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              _buildCopyableAccountNumber(context),

              _detailRow(
                'Account Type',
                accountType ?? 'Not available',
              ),

              _detailRow(
                'Currency',
                currency ?? 'NGN',
              ),

              _detailRow(
                'Available Balance',
                availableBalance == null
                    ? 'Not available'
                    : '${currency ?? 'NGN'} ${availableBalance!.toStringAsFixed(2)}',
              ),

              const SizedBox(height: 15),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // COPY ACCOUNT NUMBER
  // ============================================================

  Widget _buildCopyableAccountNumber(BuildContext context) {
    final number = accountNumber?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Account Number',
            style: TextStyle(color: mutedColor),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    number.isEmpty ? 'Not available' : number,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),

                if (number.isNotEmpty) ...[
                  const SizedBox(width: 8),

                  IconButton(
                    tooltip: 'Copy account number',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.copy,
                      color: primaryColor,
                      size: 19,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: number),
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Account number copied successfully.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DETAIL ROW
  // ============================================================

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: mutedColor),
          ),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOGIN MESSAGE
  // ============================================================

  void _showLoginMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please log in again to continue.',
        ),
      ),
    );
  }

  // ============================================================
  // ABOUT NOVARA
  // ============================================================

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Novara Bank',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Banking Without Boundaries',
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Log Out'),

          content: const Text(
            'Are you sure you want to log out of your Novara account?',
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              },
              child: const Text(
                'Log Out',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }
}