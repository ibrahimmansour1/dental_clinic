import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/l10n.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/skins.dart';
import 'presentation/providers/providers.dart';
import 'presentation/shell/app_shell.dart';

const _delegates = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
const _locales = [Locale('ar'), Locale('en')];

class DentalClinicApp extends ConsumerWidget {
  const DentalClinicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(clinicProvider);
    return state.when(
      loading: () => _bare(const Center(child: CircularProgressIndicator())),
      error: (e, _) => _bare(Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('$e')))),
      data: (d) {
        final s = d.settings;
        final skin = kSkins.firstWhere((x) => x.key == s.skin, orElse: () => kSkins.first);
        final mode = skin.darkOnly
            ? ThemeMode.dark
            : s.mode == 'light'
                ? ThemeMode.light
                : s.mode == 'dark'
                    ? ThemeMode.dark
                    : ThemeMode.system;
        final l = L10n(langFromString(s.lang));
        return MaterialApp(
          title: l.s('سجل العيادة', 'Clinic Log'),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(AppColors.of(skin, skin.darkOnly)),
          darkTheme: buildTheme(AppColors.of(skin, true)),
          themeMode: mode,
          locale: l.locale,
          supportedLocales: _locales,
          localizationsDelegates: _delegates,
          home: const AppShell(),
        );
      },
    );
  }

  Widget _bare(Widget child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(AppColors.of(kSkins.first, false)),
        home: Scaffold(body: child),
      );
}
