import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_language.dart';
import 'screens/splash_screen.dart';
import 'theme/grand_palace_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the saved language before the first MaterialApp is created.
  // This prevents a locale change from happening while startup overlays
  // or navigation elements are being built.
  await AppLanguage.load();

  runApp(const GrandPalaceApp());
}

class GrandPalaceApp extends StatefulWidget {
  const GrandPalaceApp({super.key});

  @override
  State<GrandPalaceApp> createState() => _GrandPalaceAppState();
}

class _GrandPalaceAppState extends State<GrandPalaceApp> {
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

    // Change only MaterialApp's locale. Do not replace the whole
    // application widget tree with a new MaterialApp instance.
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'The Grand Palace',
      locale: AppLanguage.notifier.value,
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: GrandPalaceTheme.lightTheme(),
      home: const SplashScreen(),
    );
  }
}
