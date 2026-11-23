// ============================================================
// NOVARA BANK - FIREBASE NOTIFICATION SERVICE
// Firebase Installation ID (FID) Registration
// ============================================================

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../screens/network/api_service.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _registeredSubscription;

  String? _installationId;
  String? _authToken;
  String? _lastRegisteredKey;

  bool _initialized = false;
  bool _registrationInProgress = false;
  bool _registrationPending = false;

  static const String _webVapidKey =
      'BLm5_HZ-ChsEhQJTvjp2X5sp6gYAfM0WtsmoEeqLT9RnM6JOXMgBDachRZffKDM2c9wuyFrNbPQp_zcJ-_Uc3Pk';

  String? get installationId => _installationId;

  String? get authToken => _authToken;

  // ============================================================
  // INITIALIZE FIREBASE MESSAGING
  // ============================================================

  Future<void> initialize() async {
    if (_initialized) return;

    _initialized = true;

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint(
        'NOVARA NOTIFICATIONS: Permission status: '
        '${settings.authorizationStatus}',
      );

      // Listen for Firebase Installation ID registration.
      _registeredSubscription = _messaging.onRegistered.listen(
        (installationId) {
          _installationId = installationId;
          _lastRegisteredKey = null;

          debugPrint(
            'NOVARA NOTIFICATIONS: Firebase installation registered.',
          );

          unawaited(_sendDeviceRegistration());
        },
        onError: (error) {
          debugPrint(
            'NOVARA NOTIFICATIONS: Installation registration error: $error',
          );
        },
      );

      // Register Firebase Messaging.
      if (kIsWeb) {
        await _messaging.register(
          vapidKey: _webVapidKey,
          serviceWorkerScriptPath: 'firebase-messaging-sw.js',
        );
      } else {
        await _messaging.register();
      }

      // Listen for foreground notifications.
      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen(
        _handleForegroundMessage,
      );

      // Listen when a user opens a notification.
      _openedSubscription =
          FirebaseMessaging.onMessageOpenedApp.listen(
        _handleNotificationTap,
      );

      // Handle a notification that opened the app from terminated state.
      final initialMessage =
          await _messaging.getInitialMessage();

      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      debugPrint(
        'NOVARA NOTIFICATIONS: Initialization completed.',
      );
    } catch (error, stackTrace) {
      debugPrint(
        'NOVARA NOTIFICATIONS: Initialization failed: $error',
      );

      debugPrint('$stackTrace');

      _initialized = false;
    }
  }

  // ============================================================
  // REGISTER DEVICE AFTER LOGIN
  // ============================================================

  Future<void> registerDevice(String token) async {
    if (token.trim().isEmpty) {
      debugPrint(
        'NOVARA NOTIFICATIONS: Authentication token is empty.',
      );
      return;
    }

    _authToken = token.trim();

    await _sendDeviceRegistration();
  }

  // ============================================================
  // SEND FID TO NOVARA BACKEND
  // ============================================================

  Future<void> _sendDeviceRegistration() async {
    if (_authToken == null ||
        _authToken!.isEmpty ||
        _installationId == null ||
        _installationId!.isEmpty) {
      return;
    }

    final currentKey = '$_authToken|$_installationId';

    if (_lastRegisteredKey == currentKey) {
      return;
    }

    if (_registrationInProgress) {
      _registrationPending = true;
      return;
    }

    _registrationInProgress = true;

    try {
      do {
        _registrationPending = false;

        final currentToken = _authToken;
        final currentInstallationId = _installationId;

        if (currentToken == null ||
            currentInstallationId == null) {
          break;
        }

        final registrationKey =
            '$currentToken|$currentInstallationId';

        if (_lastRegisteredKey == registrationKey) {
          continue;
        }

        await ApiService.registerNotificationDevice(
          token: currentToken,
          installationId: currentInstallationId,
          platform: _getPlatform(),
        );

        _lastRegisteredKey = registrationKey;

        debugPrint(
          'NOVARA NOTIFICATIONS: Device registered with Novara backend.',
        );
      } while (_registrationPending);
    } catch (error) {
      debugPrint(
        'NOVARA NOTIFICATIONS: Backend registration failed: $error',
      );
    } finally {
      _registrationInProgress = false;

      if (_registrationPending) {
        _registrationPending = false;
        unawaited(_sendDeviceRegistration());
      }
    }
  }

  // ============================================================
  // PLATFORM DETECTION
  // ============================================================

  String _getPlatform() {
    if (kIsWeb) {
      return 'web';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';

      case TargetPlatform.iOS:
        return 'ios';

      case TargetPlatform.macOS:
        return 'macos';

      case TargetPlatform.windows:
        return 'windows';

      case TargetPlatform.linux:
        return 'linux';

      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }

  // ============================================================
  // UNREGISTER DEVICE
  // ============================================================

  Future<void> unregisterDevice() async {
    final token = _authToken;
    final id = _installationId;

    if (token == null || id == null) {
      _authToken = null;
      _lastRegisteredKey = null;
      return;
    }

    try {
      await ApiService.unregisterNotificationDevice(
        token: token,
        installationId: id,
      );

      _authToken = null;
      _lastRegisteredKey = null;

      debugPrint(
        'NOVARA NOTIFICATIONS: Device unregistered.',
      );
    } catch (error) {
      debugPrint(
        'NOVARA NOTIFICATIONS: Device unregistration failed: $error',
      );
    }
  }

  // ============================================================
  // FOREGROUND NOTIFICATION HANDLER
  // ============================================================

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint(
      'NOVARA NOTIFICATION: Foreground message received.',
    );

    debugPrint(
      'Title: ${message.notification?.title}',
    );

    debugPrint(
      'Body: ${message.notification?.body}',
    );

    debugPrint(
      'Data: ${message.data}',
    );
  }

  // ============================================================
  // NOTIFICATION TAP HANDLER
  // ============================================================

  void _handleNotificationTap(RemoteMessage message) {
    debugPrint(
      'NOVARA NOTIFICATION: Notification opened.',
    );

    debugPrint(
      'Data: ${message.data}',
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _registeredSubscription?.cancel();

    _foregroundSubscription = null;
    _openedSubscription = null;
    _registeredSubscription = null;

    _initialized = false;
  }
}