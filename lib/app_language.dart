import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global application language.
///
/// The selected language is stored locally and survives closing/reopening
/// the application.
class AppLanguage {
  AppLanguage._();

  static const String preferenceKey = 'app_language';

  static final ValueNotifier<Locale> notifier = ValueNotifier<Locale>(
    const Locale('en'),
  );

  static bool get isHindi {
    return notifier.value.languageCode == 'hi';
  }

  static String text(String english, String hindi) {
    return isHindi ? hindi : english;
  }

  // ==========================================================
  // LOAD LANGUAGE
  // ==========================================================

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final saved = prefs.getString(preferenceKey);

    final newLocale = saved == 'Hindi'
        ? const Locale('hi')
        : const Locale('en');

    if (notifier.value.languageCode != newLocale.languageCode) {
      notifier.value = newLocale;
    }
  }

  // ==========================================================
  // SET LANGUAGE
  //
  // This method saves AND immediately changes the language.
  // Use this when there is no open dialog/overlay.
  // ==========================================================

  static Future<void> setLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(preferenceKey, language);

    final newLocale = language == 'Hindi'
        ? const Locale('hi')
        : const Locale('en');

    if (notifier.value.languageCode != newLocale.languageCode) {
      notifier.value = newLocale;
    }
  }

  // ==========================================================
  // SAVE LANGUAGE ONLY
  //
  // Used by SettingsScreen.
  //
  // IMPORTANT:
  // This does NOT rebuild MaterialApp immediately.
  // The dialog can therefore close safely first.
  // ==========================================================

  static Future<void> saveLanguageOnly(String language) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(preferenceKey, language);
  }

  // ==========================================================
  // APPLY LANGUAGE
  //
  // Called AFTER the language dialog has completely closed.
  // ==========================================================

  static void applyLanguage(String language) {
    final newLocale = language == 'Hindi'
        ? const Locale('hi')
        : const Locale('en');

    if (notifier.value.languageCode != newLocale.languageCode) {
      notifier.value = newLocale;
    }
  }

  // ==========================================================
  // SET LOCALE
  // ==========================================================

  static Future<void> setLocale(Locale locale) async {
    final language = locale.languageCode == 'hi' ? 'Hindi' : 'English';

    await setLanguage(language);
  }

  // ==========================================================
  // SAVED LANGUAGE NAME
  // ==========================================================

  static String get savedLanguageName {
    return isHindi ? 'Hindi' : 'English';
  }

  // ==========================================================
  // DISPLAY LANGUAGE
  // ==========================================================

  static String get displayLanguage {
    return isHindi ? 'हिन्दी' : 'English';
  }
}

/// Optional language builder.
///
/// It rebuilds its child whenever the application language changes.
class AppLanguageBuilder extends StatefulWidget {
  final Widget Function(Locale locale) builder;

  const AppLanguageBuilder({super.key, required this.builder});

  @override
  State<AppLanguageBuilder> createState() => _AppLanguageBuilderState();
}

class _AppLanguageBuilderState extends State<AppLanguageBuilder> {
  @override
  void initState() {
    super.initState();

    AppLanguage.notifier.addListener(_languageChanged);
  }

  @override
  void dispose() {
    AppLanguage.notifier.removeListener(_languageChanged);

    super.dispose();
  }

  void _languageChanged() {
    if (!mounted) {
      return;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(AppLanguage.notifier.value);
  }
}
