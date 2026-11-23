import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService {
  ApiService._();

  // ============================================================
  // API BASE URL
  // ============================================================

  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return 'http://localhost:5000';
    }

    return 'http://10.0.2.2:5000';
  }

  // ============================================================
  // REGISTER CUSTOMER
  // ============================================================

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone.trim();

    if (normalizedName.isEmpty) {
      throw Exception('Please enter your full name.');
    }

    if (normalizedEmail.isEmpty) {
      throw Exception('Please enter your email address.');
    }

    if (normalizedPhone.isEmpty) {
      throw Exception('Please enter your phone number.');
    }

    if (password.isEmpty) {
      throw Exception('Please enter your password.');
    }

    return _post(
      '/api/auth/register',
      {
        'fullName': normalizedName,
        'email': normalizedEmail,
        'phone': normalizedPhone,
        'password': password,
      },
      expectedStatusCode: 201,
    );
  }

  // ============================================================
  // VERIFY EMAIL OTP
  // ============================================================

  static Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedOtp = otp.trim();

    if (normalizedEmail.isEmpty) {
      throw Exception('Email address is required.');
    }

    if (!RegExp(r'^\d{6}$').hasMatch(normalizedOtp)) {
      throw Exception('Enter the six-digit verification code.');
    }

    return _post(
      '/api/auth/verify-otp',
      {
        'email': normalizedEmail,
        'otp': normalizedOtp,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // RESEND EMAIL OTP
  // ============================================================

  static Future<Map<String, dynamic>> resendOtp({
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty) {
      throw Exception('Email address is required.');
    }

    return _post(
      '/api/auth/resend-otp',
      {
        'email': normalizedEmail,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // CUSTOMER LOGIN
  // ============================================================

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty) {
      throw Exception('Please enter your email address.');
    }

    if (password.isEmpty) {
      throw Exception('Please enter your password.');
    }

    return _post(
      '/api/auth/login',
      {
        'email': normalizedEmail,
        'password': password,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // GET LOGGED-IN CUSTOMER'S BANK ACCOUNT
  // ============================================================

  static Future<Map<String, dynamic>> getMyAccount({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/accounts/me',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // CARDS
  // ============================================================

  static Future<Map<String, dynamic>> getCards({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/cards',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> requestCard({
    required String token,
    required int accountId,
    required String cardType,
  }) {
    if (!['virtual', 'physical'].contains(cardType)) {
      throw Exception('Select a valid card type.');
    }

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/cards/request',
      token: token,
      body: {
        'accountId': accountId,
        'cardType': cardType,
      },
      expectedStatusCode: 201,
    );
  }

  static Future<Map<String, dynamic>> freezeCard({
    required String token,
    required int cardId,
  }) {
    return _authorizedRequest(
      method: 'PATCH',
      endpoint: '/api/cards/$cardId/freeze',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> unfreezeCard({
    required String token,
    required int cardId,
  }) {
    return _authorizedRequest(
      method: 'PATCH',
      endpoint: '/api/cards/$cardId/unfreeze',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> blockCard({
    required String token,
    required int cardId,
  }) {
    return _authorizedRequest(
      method: 'PATCH',
      endpoint: '/api/cards/$cardId/block',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // TRANSACTION HISTORY
  // ============================================================

  static Future<Map<String, dynamic>> getTransactions({
    required String token,
    int limit = 20,
    int offset = 0,
  }) {
    final safeLimit = limit < 1 ? 20 : (limit > 100 ? 100 : limit);
    final safeOffset = offset < 0 ? 0 : offset;

    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/transactions?limit=$safeLimit&offset=$safeOffset',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // ACCOUNT STATEMENT
  // ============================================================

  static Future<Map<String, dynamic>> getStatement({
    required String token,
    required String from,
    required String to,
    int limit = 100,
    int offset = 0,
  }) {
    final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

    if (!datePattern.hasMatch(from) || !datePattern.hasMatch(to)) {
      throw Exception('Please choose a valid statement period.');
    }

    final safeLimit = limit < 1 ? 100 : (limit > 100 ? 100 : limit);
    final safeOffset = offset < 0 ? 0 : offset;

    return _authorizedRequest(
      method: 'GET',
      endpoint:
          '/api/statement?from=$from&to=$to&limit=$safeLimit&offset=$safeOffset',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // TRANSACTION PIN STATUS
  // ============================================================

  static Future<Map<String, dynamic>> getPinStatus({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/pin/status',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // SET TRANSACTION PIN
  // ============================================================

  static Future<Map<String, dynamic>> setupTransactionPin({
    required String token,
    required String pin,
    required String confirmPin,
  }) async {
    _validatePin(pin);

    if (confirmPin != pin) {
      throw Exception('Your PINs do not match.');
    }

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/pin/setup',
      token: token,
      body: {
        'pin': pin,
        'confirmPin': confirmPin,
      },
      expectedStatusCode: 201,
    );
  }

  // ============================================================
  // VERIFY TRANSACTION PIN
  // ============================================================

  static Future<Map<String, dynamic>> verifyTransactionPin({
    required String token,
    required String pin,
  }) {
    _validatePin(pin);

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/pin/verify',
      token: token,
      body: {
        'pin': pin,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // CHANGE TRANSACTION PIN
  // ============================================================

  static Future<Map<String, dynamic>> changeTransactionPin({
    required String token,
    required String currentPin,
    required String newPin,
    required String confirmPin,
  }) async {
    _validatePin(currentPin);
    _validatePin(newPin);

    if (newPin == currentPin) {
      throw Exception(
        'Your new PIN must be different from your current PIN.',
      );
    }

    if (confirmPin != newPin) {
      throw Exception('Your new PINs do not match.');
    }

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/pin/change',
      token: token,
      body: {
        'currentPin': currentPin,
        'newPin': newPin,
        'confirmPin': confirmPin,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // BUDGETS
  // ============================================================

  static Future<Map<String, dynamic>> getBudgets({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/budget',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> getBudgetAccount({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/accounts/me',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> createBudget({
    required String token,
    required int accountId,
    required String category,
    required double budgetAmount,
    required String period,
    required String startDate,
    required String endDate,
  }) {
    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/budget',
      token: token,
      body: {
        'accountId': accountId,
        'category': category,
        'budgetAmount': budgetAmount,
        'period': period,
        'startDate': startDate,
        'endDate': endDate,
      },
      expectedStatusCode: 201,
    );
  }

  static Future<Map<String, dynamic>> updateBudget({
    required String token,
    required int budgetId,
    required String category,
    required double budgetAmount,
    required String period,
    required String endDate,
  }) {
    return _authorizedRequest(
      method: 'PUT',
      endpoint: '/api/budget/$budgetId',
      token: token,
      body: {
        'category': category,
        'budgetAmount': budgetAmount,
        'period': period,
        'endDate': endDate,
      },
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> addBudgetSpending({
    required String token,
    required int budgetId,
    required double amount,
    required String description,
  }) {
    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/budget/$budgetId/spending',
      token: token,
      body: {
        'amount': amount,
        'description': description,
      },
      expectedStatusCode: 201,
    );
  }

  static Future<Map<String, dynamic>> getBudgetHistory({
    required String token,
    required int budgetId,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/budget/$budgetId/history',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> deleteBudget({
    required String token,
    required int budgetId,
  }) {
    return _authorizedRequest(
      method: 'DELETE',
      endpoint: '/api/budget/$budgetId',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // SAVINGS
  // ============================================================

  static Future<Map<String, dynamic>> getSavings({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/savings',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // CREATE SAVINGS PLAN
  // ============================================================

  static Future<Map<String, dynamic>> createSavings({
    required String token,
    required String savingsName,
    required String savingsType,
    double? targetAmount,
    int? durationDays,
    int? accountId,
  }) async {
    if (savingsName.trim().isEmpty) {
      throw Exception('Please enter a savings name.');
    }

    if (!['flexible', 'fixed'].contains(savingsType)) {
      throw Exception('Select a valid savings type.');
    }

    if (targetAmount != null && targetAmount <= 0) {
      throw Exception('Enter a valid savings target.');
    }

    if (savingsType == 'fixed' &&
        (durationDays == null ||
            durationDays < 1 ||
            durationDays > 3650)) {
      throw Exception('Enter a valid savings duration.');
    }

    if (accountId != null && accountId < 1) {
      throw Exception('Invalid bank account.');
    }

    final Map<String, dynamic> body = {
      'savingsName': savingsName.trim(),
      'savingsType': savingsType,
    };

    if (targetAmount != null) {
      body['targetAmount'] = targetAmount;
    }

    if (savingsType == 'fixed') {
      body['durationDays'] = durationDays;
    }

    if (accountId != null) {
      body['accountId'] = accountId;
    }

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/savings/create',
      token: token,
      body: body,
      expectedStatusCode: 201,
    );
  }

  // ============================================================
  // DEPOSIT INTO SAVINGS
  // ============================================================

  static Future<Map<String, dynamic>> depositSavings({
    required String token,
    required int savingsId,
    required double amount,
    required String pin,
  }) {
    _validatePin(pin);

    if (amount <= 0) {
      throw Exception('Enter a valid deposit amount.');
    }

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/savings/$savingsId/deposit',
      token: token,
      body: {
        'amount': amount,
        'pin': pin,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // WITHDRAW FROM SAVINGS
  // ============================================================

  static Future<Map<String, dynamic>> withdrawSavings({
    required String token,
    required int savingsId,
    required double amount,
    required String pin,
  }) {
    _validatePin(pin);

    if (amount <= 0) {
      throw Exception('Enter a valid withdrawal amount.');
    }

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/savings/$savingsId/withdraw',
      token: token,
      body: {
        'amount': amount,
        'pin': pin,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // GET SAVINGS TRANSACTION HISTORY
  // ============================================================

  static Future<Map<String, dynamic>> getSavingsHistory({
    required String token,
    required int savingsId,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/savings/$savingsId/history',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // AUTOMATIC SAVINGS
  // ============================================================

  static Future<Map<String, dynamic>> getAutomaticSavings({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/savings/automatic',
      token: token,
      expectedStatusCode: 200,
    );
  }

  static Future<Map<String, dynamic>> createAutomaticSavings({
    required String token,
    required int savingsId,
    required double amount,
    required String frequency,
    required String pin,
  }) {
    _validatePin(pin);

    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/savings/automatic',
      token: token,
      body: {
        'savingsId': savingsId,
        'amount': amount,
        'frequency': frequency,
        'pin': pin,
      },
      expectedStatusCode: 201,
    );
  }

  static Future<Map<String, dynamic>> updateAutomaticSavingsStatus({
    required String token,
    required int automaticSavingsId,
    required String status,
    required String pin,
  }) {
    _validatePin(pin);

    return _authorizedRequest(
      method: 'PATCH',
      endpoint: '/api/savings/automatic/$automaticSavingsId/status',
      token: token,
      body: {
        'status': status,
        'pin': pin,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // CHECK BACKEND HEALTH
  // ============================================================

  static Future<Map<String, dynamic>> checkServerHealth() async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/api/health'),
          headers: const {
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    return _decodeResponse(
      response,
      expectedStatusCode: 200,
    );
  }

     // ============================================================
  // REGISTER DEVICE FOR PUSH NOTIFICATIONS
  // ============================================================

  static Future<Map<String, dynamic>> registerNotificationDevice({
    required String token,
    required String installationId,
    required String platform,
  }) {
    return _authorizedRequest(
      method: 'POST',
      endpoint: '/api/notifications/register-device',
      token: token,
      body: {
        'installationId': installationId,
        'platform': platform,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // UNREGISTER DEVICE FROM PUSH NOTIFICATIONS
  // ============================================================

  static Future<Map<String, dynamic>> unregisterNotificationDevice({
    required String token,
    required String installationId,
  }) {
    return _authorizedRequest(
      method: 'DELETE',
      endpoint: '/api/notifications/unregister-device',
      token: token,
      body: {
        'installationId': installationId,
      },
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // GET NOTIFICATION HISTORY
  // ============================================================

  static Future<Map<String, dynamic>> getNotifications({
    required String token,
    int limit = 50,
    int offset = 0,
  }) {
    return _authorizedRequest(
      method: 'GET',
      endpoint: '/api/notifications?limit=$limit&offset=$offset',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // MARK ONE NOTIFICATION AS READ
  // ============================================================

  static Future<Map<String, dynamic>> markNotificationAsRead({
    required String token,
    required int notificationId,
  }) {
    return _authorizedRequest(
      method: 'PATCH',
      endpoint: '/api/notifications/$notificationId/read',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // MARK ALL NOTIFICATIONS AS READ
  // ============================================================

  static Future<Map<String, dynamic>> markAllNotificationsAsRead({
    required String token,
  }) {
    return _authorizedRequest(
      method: 'PATCH',
      endpoint: '/api/notifications/read-all',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // DELETE NOTIFICATION
  // ============================================================

  static Future<Map<String, dynamic>> deleteNotification({
    required String token,
    required int notificationId,
  }) {
    return _authorizedRequest(
      method: 'DELETE',
      endpoint: '/api/notifications/$notificationId',
      token: token,
      expectedStatusCode: 200,
    );
  }

  // ============================================================
  // VALIDATE AUTHENTICATION TOKEN
  // ============================================================

  static void _validateToken(String token) {
    if (token.trim().isEmpty) {
      throw Exception(
        'Your login session has expired. Please log in again.',
      );
    }
  }

  // ============================================================
  // VALIDATE FOUR-DIGIT TRANSACTION PIN
  // ============================================================

  static void _validatePin(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw Exception(
        'Your transaction PIN must contain exactly four digits.',
      );
    }
  }

  // ============================================================
  // AUTHORIZED REQUEST
  // ============================================================

  static Future<Map<String, dynamic>> _authorizedRequest({
    required String method,
    required String endpoint,
    required String token,
    Map<String, dynamic>? body,
    required int expectedStatusCode,
  }) async {
    _validateToken(token);

    final request = http.Request(
      method,
      Uri.parse('$baseUrl$endpoint'),
    )
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer ${token.trim()}',
      });

    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }

    final client = http.Client();

    try {
      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 20));

      final response = await http.Response.fromStream(
        streamedResponse,
      ).timeout(const Duration(seconds: 20));

      return _decodeResponse(
        response,
        expectedStatusCode: expectedStatusCode,
      );
    } finally {
      client.close();
    }
  }

  // ============================================================
  // INTERNAL POST REQUEST
  // ============================================================

  static Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, dynamic> body, {
    required int expectedStatusCode,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl$endpoint'),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));

    return _decodeResponse(
      response,
      expectedStatusCode: expectedStatusCode,
    );
  }

  // ============================================================
  // DECODE AND VALIDATE BACKEND RESPONSES
  // ============================================================

  static Map<String, dynamic> _decodeResponse(
    http.Response response, {
    required int expectedStatusCode,
  }) {
    final dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception(
        'The server returned an invalid response. Please try again.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected response from the server.');
    }

    if (response.statusCode == expectedStatusCode &&
        decoded['success'] == true) {
      return decoded;
    }

    final message = decoded['message']?.toString();

    if (message != null && message.isNotEmpty) {
      throw Exception(message);
    }

    throw Exception(
      'Request failed with status code ${response.statusCode}.',
    );
  }
}