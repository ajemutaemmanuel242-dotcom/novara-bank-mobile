import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'services/notification_service.dart';

// Theme (light / dark mode)
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

// Localization
import 'l10n/locale_controller.dart';
import 'l10n/generated/app_localizations.dart';

// Authentication
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/pin_setup_screen.dart';
import 'screens/auth/otp_verification_screen.dart';
import 'screens/auth/forgot_password_screen.dart';

// Home
import 'screens/home/home_screen.dart';
import 'screens/home/profile_screen.dart';
import 'screens/home/withdrawal_screen.dart';

// Settings
import 'screens/settings/settings_screen.dart';
import 'screens/settings/language_screen.dart';

// Transfers
import 'screens/transfers/transfer_screen.dart';

// Payments
import 'screens/payments/airtime_screen.dart';
import 'screens/payments/data_screen.dart';
import 'screens/payments/pay_bills_screen.dart';

// Other screens
import 'screens/cards/cards_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/services/services_screen.dart';
import 'screens/support/help_centre_screen.dart';
import 'screens/accounts/accounts_screen.dart';

// Features
import 'screens/features/budget_screen.dart';
import 'screens/features/transaction_history_screen.dart';
import 'screens/features/statement_screen.dart';
import 'screens/features/deposit_screen.dart';

// Savings
import 'screens/savings/savings_screen.dart';

// ==========================================
// NOVARA BANK - FIREBASE BACKGROUND HANDLER
// ==========================================

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Novara background notification: ${message.messageId}',
  );

  debugPrint(
    'Notification data: ${message.data}',
  );
}

// ==========================================
// NOVARA BANK - MAIN FUNCTION
// ==========================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register Firebase background handler.
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS)) {
    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );
  }

  // Load saved application language.
  await LocaleController.instance.load();

  // Load saved light / dark mode.
  await ThemeController.init();

  // Start Novara Bank.
  runApp(const NovaraApp());

  // Initialize notifications without delaying the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(NotificationService.instance.initialize());
  });
}

// ==========================================
// NOVARA BANK APPLICATION
// ==========================================

class NovaraApp extends StatelessWidget {
  const NovaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      // Rebuild when the language OR the theme changes.
      animation: Listenable.merge([
        LocaleController.instance,
        ThemeController.instance,
      ]),
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Novara Bank',

          // Light / dark mode
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeController.instance.value,

          locale: LocaleController.instance.locale,

          supportedLocales: AppLocalizations.supportedLocales,

          localizationsDelegates:
              AppLocalizations.localizationsDelegates,

          initialRoute: '/',

          routes: {
            // ==================================
            // AUTHENTICATION
            // ==================================

            '/': (context) => const SplashScreen(),

            '/login': (context) => const LoginScreen(),

            '/register': (context) => const RegisterScreen(),

            '/pin-setup': (context) => const PinSetupScreen(),

            '/otp-verification': (context) =>
                const OtpVerificationScreen(),

            '/forgot-password': (context) =>
                ForgotPasswordScreen(),

            // ==================================
            // HOME
            // ==================================

            '/home': (context) => const HomeScreen(),

            // ==================================
            // PROFILE
            // ==================================

            '/profile': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              final user =
                  arguments is Map ? arguments['user'] : null;

              final account =
                  arguments is Map ? arguments['account'] : null;

              final availableBalance =
                  account is Map
                      ? account['availableBalance']
                      : null;

              return ProfileScreen(
                token: token is String ? token : null,

                customerName:
                    user is Map && user['fullName'] is String
                        ? user['fullName'] as String
                        : null,

                email:
                    user is Map && user['email'] is String
                        ? user['email'] as String
                        : null,

                accountNumber:
                    account is Map &&
                            account['accountNumber'] is String
                        ? account['accountNumber'] as String
                        : null,

                accountType:
                    account is Map &&
                            account['accountType'] is String
                        ? account['accountType'] as String
                        : null,

                currency:
                    account is Map &&
                            account['currency'] is String
                        ? account['currency'] as String
                        : null,

                availableBalance: availableBalance is num
                    ? availableBalance.toDouble()
                    : null,
              );
            },

            // ==================================
            // SETTINGS
            // ==================================

            '/settings': (context) => const SettingsScreen(),

            '/language': (context) => const LanguageScreen(),

            // ==================================
            // TRANSFERS
            // ==================================

            '/transfer': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              final account =
                  arguments is Map ? arguments['account'] : null;

              final accountId =
                  account is Map ? account['id'] : null;

              return TransferScreen(
                authToken: token is String ? token : '',
                accountId:
                    accountId != null ? accountId.toString() : '',
              );
            },

            // ==================================
            // PAYMENTS
            // ==================================

            '/airtime': (context) => const AirtimeScreen(),

            '/data': (context) => const DataScreen(),

            '/pay-bills': (context) => const PayBillsScreen(),

            // ==================================
            // CARDS
            // ==================================

            '/cards': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return CardsScreen(
                token: token is String ? token : null,
              );
            },

            // ==================================
            // NOTIFICATIONS
            // ==================================

            '/notifications': (context) =>
                const NotificationsScreen(),

            // ==================================
            // SERVICES
            // ==================================

            '/services': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return ServicesScreen(
                token: token is String ? token : null,
              );
            },

            // ==================================
            // HELP CENTRE
            // ==================================

            '/help': (context) => const HelpCentreScreen(),

            '/help-centre': (context) =>
                const HelpCentreScreen(),

            // ==================================
            // ACCOUNTS
            // ==================================

            '/accounts': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return AccountsScreen(
                token: token is String ? token : '',
              );
            },

            // ==================================
            // BUDGET
            // ==================================

            '/budget': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return BudgetScreen(
                token: token is String ? token : '',
              );
            },

            // ==================================
            // TRANSACTIONS
            // ==================================

            '/transactions': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return TransactionsScreen(
                token: token is String ? token : null,
              );
            },

            // ==================================
            // STATEMENTS
            // ==================================

            '/statement': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return StatementScreen(
                token: token is String ? token : null,
              );
            },

            // ==================================
            // DEPOSITS
            // ==================================

            '/deposit': (context) => const DepositScreen(),

            // ==================================
            // WITHDRAWALS
            // ==================================

            '/withdrawal': (context) =>
                const WithdrawalScreen(),

            // ==================================
            // SAVINGS
            // ==================================

            '/savings': (context) {
              final arguments =
                  ModalRoute.of(context)?.settings.arguments;

              final token =
                  arguments is Map ? arguments['token'] : null;

              return SavingsScreen(
                token: token is String ? token : '',
              );
            },
          },
        );
      },
    );
  }
}