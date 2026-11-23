import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/screens/auth/forgot_password_screen.dart';
import 'package:mobile/screens/auth/login_screen.dart';
import 'package:mobile/screens/auth/register_screen.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/cards/cards_screen.dart';
import 'package:mobile/screens/home/profile_screen.dart';
import 'package:mobile/screens/savings/savings_screen.dart';
import 'package:mobile/screens/accounts/accounts_screen.dart';
import 'package:mobile/screens/features/budget_screen.dart';
import 'package:mobile/screens/features/transaction_history_screen.dart';
import 'package:mobile/screens/features/statement_screen.dart';
import 'package:mobile/screens/features/deposit_screen.dart';
import 'package:mobile/screens/home/withdrawal_screen.dart';
import 'package:mobile/screens/payments/airtime_screen.dart';
import 'package:mobile/screens/payments/data_screen.dart';
import 'package:mobile/screens/transfers/transfer_screen.dart';

Widget createTestApp() {
  return MaterialApp(
    home: const LoginScreen(),
    routes: {
      '/forgot-password': (context) => const ForgotPasswordScreen(),
      '/register': (context) => const RegisterScreen(),
    },
  );
}

Widget createHomeTestApp() {
  return MaterialApp(
    home: const HomeScreen(),
    routes: {
      '/transfer': (context) => const TransferScreen(
      authToken: 'test-token',
      accountId: 'test-account',
    ),
      '/airtime': (context) => const AirtimeScreen(),
      '/data': (context) => const DataScreen(),
      '/deposit': (context) => const DepositScreen(),
      '/withdrawal': (context) => const WithdrawalScreen(),
      '/savings': (context) => const SavingsScreen(token: 'test-token'),
      '/accounts': (context) => const AccountsScreen(),
      '/budget': (context) => const BudgetScreen(token: 'test-token'),
      '/transactions': (context) => const TransactionsScreen(token: null),
      '/statement': (context) => const StatementScreen(token: null),
      '/cards': (context) => const CardsScreen(),
    },
  );
}

void main() {
  testWidgets('Login screen shows its main content', (tester) async {
    await tester.pumpWidget(createTestApp());

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Login screen has email and password fields', (tester) async {
    await tester.pumpWidget(createTestApp());

    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('Forgot password navigation works', (tester) async {
    await tester.pumpWidget(createTestApp());

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
  });

  testWidgets('Registration navigation works', (tester) async {
    await tester.pumpWidget(createTestApp());

    await tester.ensureVisible(find.text('Create Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  testWidgets('Home quick actions open their feature screens', (tester) async {
    await tester.pumpWidget(createHomeTestApp());

    await tester.tap(find.text('Transfer').first);
    await tester.pumpAndSettle();
    expect(find.text('Transfer Money'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Airtime').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Airtime').first);
    await tester.pumpAndSettle();
    expect(find.text('Select amount'), findsOneWidget);
    expect(find.text('Data bundles'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Data').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data').first);
    await tester.pumpAndSettle();
    expect(find.text('Data Bundles'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Deposit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deposit'));
    await tester.pumpAndSettle();
    expect(find.text('Add money to your account'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Withdraw'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle();
    expect(find.text('Withdraw Money'), findsOneWidget);
  });

  testWidgets('Home bottom navigation switches to existing screens', (
    tester,
  ) async {
    await tester.pumpWidget(createHomeTestApp());

    expect(find.text('Services'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Services'), findsNothing);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('My Profile'), findsNothing);

    await tester.tap(find.text('Transactions').last);
    await tester.pumpAndSettle();
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(find.text('My Profile'), findsNothing);

    await tester.tap(find.text('Cards').last);
    await tester.pumpAndSettle();
    expect(find.byType(CardsScreen), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Services'), findsNothing);
  });

  testWidgets('Savings service opens the existing savings screen', (
    tester,
  ) async {
    await tester.pumpWidget(createHomeTestApp());

    await tester.ensureVisible(find.text('Savings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Savings'));
    await tester.pumpAndSettle();

    expect(find.byType(SavingsScreen), findsOneWidget);
  });

  testWidgets('Statement service opens the statement screen', (tester) async {
    await tester.pumpWidget(createHomeTestApp());

    await tester.ensureVisible(find.text('Statement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statement'));
    await tester.pumpAndSettle();

    expect(find.byType(StatementScreen), findsOneWidget);
    expect(find.text('Account statement'), findsOneWidget);
    expect(
      find.text('Your login session is missing. Please log in again.'),
      findsOneWidget,
    );
  });

  testWidgets('Home services open accounts, budget and transactions', (
    tester,
  ) async {
    await tester.pumpWidget(createHomeTestApp());

    await tester.ensureVisible(find.text('Accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountsScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.byType(BudgetScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionsScreen), findsOneWidget);
  });

  testWidgets('Profile shows customer email and whole-unit balance', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ProfileScreen(
          customerName: 'Novara Customer',
          email: 'customer@example.com',
          availableBalance: 12345,
        ),
      ),
    );

    expect(find.text('customer@example.com'), findsOneWidget);
    expect(find.text('₦12,345'), findsOneWidget);
    expect(find.text('₦12,345.00'), findsNothing);
  });
}
