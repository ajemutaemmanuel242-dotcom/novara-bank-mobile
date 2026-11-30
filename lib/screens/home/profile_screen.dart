import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/app_theme.dart'; // adjust path if your theme folder is elsewhere
import '../../theme/theme_controller.dart';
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

  bool get _hasToken => token != null && token!.trim().isNotEmpty;

  // ------------------------------------------------------------
  // Theme helpers (work in both light and dark mode)
  // ------------------------------------------------------------
  static bool _isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;

  /// Navy in light mode, gold in dark mode.
  static Color _accent(BuildContext c) =>
      _isDark(c) ? AppColors.gold : AppColors.navy;

  static Color _text(BuildContext c) => Theme.of(c).colorScheme.onSurface;

  static Color _surface(BuildContext c) => Theme.of(c).colorScheme.surface;

  static const Color _muted = AppColors.textMuted;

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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.profile,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _text(context),
          ),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: _text(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _buildProfileHeader(displayName, displayEmail),

          const SizedBox(height: 25),

          _sectionTitle('ACCOUNT'),

          _profileTile(
            context,
            icon: Icons.person_outline,
            title: l10n.personalInformation,
            subtitle: 'View your personal information',
            onTap: () {
              _showPersonalInformation(context, displayName, displayEmail);
            },
          ),

          _profileTile(
            context,
            icon: Icons.account_balance_outlined,
            title: l10n.accountDetails,
            subtitle: 'View your account information',
            onTap: () => _showAccountDetails(context),
          ),

          const SizedBox(height: 22),

          _sectionTitle('PREFERENCES'),

          _profileTile(
            context,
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
                  builder: (_) => TransactionPinScreen(token: token!),
                ),
              );
            },
          ),

          _profileTile(
            context,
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

          // NEW: Light / Dark / System
          _appearanceTile(context),

          _profileTile(
            context,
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
            context,
            icon: Icons.language_outlined,
            title: l10n.language,
            subtitle: 'Choose your preferred language',
            onTap: () => Navigator.pushNamed(context, '/language'),
          ),

          const SizedBox(height: 22),

          _sectionTitle('SUPPORT'),

          _profileTile(
            context,
            icon: Icons.help_outline,
            title: l10n.helpCentre,
            subtitle: 'Get help and support',
            onTap: () => Navigator.pushNamed(context, '/help-centre'),
          ),

          _profileTile(
            context,
            icon: Icons.info_outline,
            title: 'About Novara Bank',
            subtitle: 'Learn more about Novara Bank',
            onTap: () => _showAbout(context),
          ),

          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout, color: Colors.red),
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
                color: _muted,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),

          const SizedBox(height: 6),

          const Center(
            child: Text(
              'Banking Without Boundaries',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ============================================================
  // PROFILE HEADER (same navy gradient as the Home balance card)
  // ============================================================

  Widget _buildProfileHeader(String name, String userEmail) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.gold.withValues(alpha: 0.15),
              border: Border.all(color: AppColors.gold, width: 2),
            ),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'N',
              style: const TextStyle(
                color: AppColors.gold,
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
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  userEmail,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),

          const Icon(
            Icons.verified_user_outlined,
            color: AppColors.gold,
            size: 26,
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
          color: _muted,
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

  Widget _iconChip(BuildContext context, IconData icon) {
    final accent = _accent(context);
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: _isDark(context) ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: accent),
    );
  }

  Widget _profileTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: _surface(context),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        leading: _iconChip(context, icon),
        title: Text(
          title,
          style: TextStyle(
            color: _text(context),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: _muted),
        onTap: onTap,
      ),
    );
  }

  // ============================================================
  // APPEARANCE (LIGHT / DARK / SYSTEM)
  // ============================================================

  Widget _appearanceTile(BuildContext context) {
    return Card(
      elevation: 0,
      color: _surface(context),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _iconChip(context, Icons.palette_outlined),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Appearance',
                        style: TextStyle(
                          color: _text(context),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Choose light, dark or match your device',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeController.instance,
              builder: (context, mode, _) => SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.settings_suggest_outlined),
                      label: Text('System'),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) =>
                      ThemeController.instance.setMode(s.first),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BOTTOM SHEET SHELL
  // ============================================================

  void _showSheet(BuildContext context, List<Widget> Function(BuildContext) children) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _surface(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children(sheetContext),
        ),
      ),
    );
  }

  Widget _sheetTitle(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: _text(context),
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
    _showSheet(context, (c) => [
          _sheetTitle(c, AppLocalizations.of(c)!.personalInformation),
          const SizedBox(height: 20),
          _detailRow(c, 'Name', name),
          _detailRow(c, 'Email', userEmail),
          const SizedBox(height: 15),
        ]);
  }

  // ============================================================
  // ACCOUNT DETAILS
  // ============================================================

  void _showAccountDetails(BuildContext context) {
    _showSheet(context, (c) => [
          _sheetTitle(c, 'Account Details'),
          const SizedBox(height: 20),
          _buildCopyableAccountNumber(c),
          _detailRow(c, 'Account Type', accountType ?? 'Not available'),
          _detailRow(c, 'Currency', currency ?? 'NGN'),
          _detailRow(
            c,
            'Available Balance',
            availableBalance == null
                ? 'Not available'
                : '${currency ?? 'NGN'} ${availableBalance!.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 15),
        ]);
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
          const Text('Account Number', style: TextStyle(color: _muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    number.isEmpty ? 'Not available' : number,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _text(context),
                    ),
                  ),
                ),
                if (number.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Copy account number',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.copy, color: _accent(context), size: 19),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: number));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Account number copied successfully.'),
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

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: _muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: _text(context),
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
      const SnackBar(content: Text('Please log in again to continue.')),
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