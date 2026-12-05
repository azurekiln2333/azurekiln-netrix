import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/localization.dart';
import 'core/registry.dart';
import 'core/theme.dart';
import 'ui/home_page.dart';

void main() {
  runApp(const NetrixApp());
}

class NetrixApp extends StatefulWidget {
  const NetrixApp({super.key, this.locale});

  final Locale? locale;

  @override
  State<NetrixApp> createState() => _NetrixAppState();
}

class _NetrixAppState extends State<NetrixApp> {
  final ValueNotifier<ThemeMode> _mode = ValueNotifier(ThemeMode.system);

  @override
  void dispose() {
    _mode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _mode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Netrix',
          debugShowCheckedModeBanner: false,
          locale: widget.locale,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            NetrixLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: NetrixLocalizations.supportedLocales,
          theme: buildNetrixTheme(Brightness.light),
          darkTheme: buildNetrixTheme(Brightness.dark),
          themeMode: mode,
          home: HomePage(
            tools: kTools,
            themeMode: _mode,
          ),
        );
      },
    );
  }
}
