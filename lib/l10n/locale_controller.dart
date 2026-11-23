import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends ChangeNotifier {
  LocaleController._();

  static final LocaleController instance = LocaleController._();

  static const String _preferenceKey = 'novara_selected_language_code';

  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();

    final languageCode = preferences.getString(_preferenceKey);

    const supportedCodes = ['en', 'fr', 'ar', 'es', 'pt', 'ha'];

    if (languageCode != null &&
        supportedCodes.contains(languageCode)) {
      _locale = Locale(languageCode);
    }
  }

  Future<void> setLocale(String languageCode) async {
    const supportedCodes = ['en', 'fr', 'ar', 'es', 'pt', 'ha'];

    if (!supportedCodes.contains(languageCode)) {
      throw ArgumentError('Unsupported language: $languageCode');
    }

    if (_locale.languageCode == languageCode) return;

    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(
      _preferenceKey,
      languageCode,
    );

    _locale = Locale(languageCode);
    notifyListeners();
  }
}