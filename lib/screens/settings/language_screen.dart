
import 'package:flutter/material.dart';

import '../../l10n/locale_controller.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  static const Color primaryColor = Color(0xFF145C42);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color textColor = Color(0xFF202936);
  static const Color mutedColor = Color(0xFF7A8494);

  bool _saving = false;

  String get _selectedLanguage =>
      LocaleController.instance.locale.languageCode;

  final List<Map<String, String>> _languages = [
    {
      'name': 'English',
      'native': 'English',
      'code': 'en',
      'region': 'United Kingdom',
    },
    {
      'name': 'French',
      'native': 'Français',
      'code': 'fr',
      'region': 'France',
    },
    {
      'name': 'Arabic',
      'native': 'العربية',
      'code': 'ar',
      'region': 'Middle East',
    },
    {
      'name': 'Spanish',
      'native': 'Español',
      'code': 'es',
      'region': 'Spain',
    },
    {
      'name': 'Portuguese',
      'native': 'Português',
      'code': 'pt',
      'region': 'Portugal',
    },
    {
      'name': 'Hausa',
      'native': 'Hausa',
      'code': 'ha',
      'region': 'West Africa',
    },
  ];

  Future<void> _selectLanguage(
    Map<String, String> language,
  ) async {
    final languageCode = language['code']!;
    final languageName = language['name']!;

    if (_saving || languageCode == _selectedLanguage) {
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await LocaleController.instance.setLocale(languageCode);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$languageName selected successfully.'),
          backgroundColor: primaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your language preference.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
        title: const Text(
          'Language',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.language,
                  color: Colors.white,
                  size: 35,
                ),
                SizedBox(height: 15),
                Text(
                  'Choose Your Language',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Select your preferred language for your Novara Bank experience.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'AVAILABLE LANGUAGES',
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 12),

          ..._languages.map(_buildLanguageTile),

          if (_saving) ...[
            const SizedBox(height: 15),
            const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            ),
          ],

          const SizedBox(height: 25),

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

          const SizedBox(height: 5),

          const Center(
            child: Text(
              'Banking Without Boundaries',
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageTile(
    Map<String, String> language,
  ) {
    final name = language['name']!;
    final native = language['native']!;
    final region = language['region']!;
    final code = language['code']!;

    final isSelected = _selectedLanguage == code;

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 11),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected
              ? primaryColor
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 7,
        ),
        onTap: _saving
            ? null
            : () => _selectLanguage(language),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.translate,
            color: primaryColor,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(
            color: textColor,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          '$native • $region',
          style: const TextStyle(
            color: mutedColor,
            fontSize: 12,
          ),
        ),
        trailing: isSelected
            ? const Icon(
                Icons.check_circle,
                color: primaryColor,
              )
            : const Icon(
                Icons.radio_button_unchecked,
                color: mutedColor,
              ),
      ),
    );
  }
}
