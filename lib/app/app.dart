import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:valyuta_kursi/app/app_info.dart';
import 'package:valyuta_kursi/app/home_shell.dart';
import 'package:valyuta_kursi/core/theme/app_theme.dart';
import 'package:valyuta_kursi/features/settings/application/settings_providers.dart';

class ValyutaApp extends ConsumerWidget {
  const ValyutaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, settings.seedColor),
      darkTheme: buildTheme(Brightness.dark, settings.seedColor),
      themeMode: settings.themeMode,
      locale: const Locale('uz'),
      supportedLocales: const [Locale('uz')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeShell(),
    );
  }
}
