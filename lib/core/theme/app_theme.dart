import 'package:flutter/material.dart';

import '../../domain/logic/stages.dart';
import 'skins.dart';

/// CSS `color-mix(in srgb, a pct%, b)`.
Color mix(Color a, Color b, double pctA) {
  final p = pctA / 100;
  return Color.from(
    alpha: a.a * p + b.a * (1 - p),
    red: a.r * p + b.r * (1 - p),
    green: a.g * p + b.g * (1 - p),
    blue: a.b * p + b.b * (1 - p),
  );
}

Color _h(int v) => Color(0xFF000000 | v);

/// Design tokens, mirroring the prototype CSS variables.
class AppColors extends ThemeExtension<AppColors> {
  final Color bg, surface, ink, accent, accentInk, danger, warn, ok;
  final List<Color> k; // stage palette k0..k7
  final Map<String, Color> status; // tooth status colours
  final bool dark, luxe;

  const AppColors({
    required this.bg,
    required this.surface,
    required this.ink,
    required this.accent,
    required this.accentInk,
    required this.danger,
    required this.warn,
    required this.ok,
    required this.k,
    required this.status,
    required this.dark,
    required this.luxe,
  });

  Color get muted => mix(ink, surface, 62);
  Color get line => mix(ink, surface, 11);
  Color get lineStrong => mix(ink, surface, 30);
  Color get surface2 => mix(accent, surface, 7);
  Color get accentSoft => mix(accent, surface, 14);
  Color get dangerSoft => mix(danger, surface, 13);
  Color get warnSoft => mix(warn, surface, 15);
  Color get okSoft => mix(ok, surface, 14);
  Color get cardBorder => luxe ? mix(accent, line, 26) : line;

  Color stage(StageColor c) => c.neutral ? lineStrong : c.accent ? accent : k[c.palette.clamp(0, 7)];
  Color stepColor(int i, int n) => k[stepColorIndex(i, n)];
  Color? toothStatus(String s) => status[s];

  factory AppColors.of(Skin skin, bool dark) {
    if (!dark) {
      return AppColors(
        bg: skin.bg,
        surface: Colors.white,
        ink: skin.ink ?? _h(0x0f2428),
        accent: skin.accent,
        accentInk: Colors.white,
        danger: _h(0xc0392b),
        warn: _h(0xa85f00),
        ok: _h(0x1f7a49),
        k: [_h(0xd6453d), _h(0xe8802c), _h(0xd1a017), _h(0x8b5cc9), _h(0x3a7bd5), _h(0x13a0a6), _h(0xc2478f), _h(0x2f9e5b)],
        status: {
          'caries': _h(0xd9822b),
          'filled': _h(0x3b82c4),
          'rct_need': _h(0xd2453a),
          'rct': _h(0x7c5cc4),
          'crown': _h(0xb8921a),
          'missing': _h(0x7f9094),
          'implant': _h(0x2f5a70),
          'fracture': _h(0x98593a),
        },
        dark: false,
        luxe: false,
      );
    }
    return AppColors(
      bg: skin.bgDark,
      surface: mix(skin.bgDark, Colors.white, 91),
      ink: skin.ink ?? _h(0xe8f1f2),
      accent: skin.accentDark,
      accentInk: _h(0x06181b),
      danger: _h(0xff8f7e),
      warn: _h(0xf2b45e),
      ok: _h(0x6fd49c),
      k: [_h(0xff7b70), _h(0xff9c52), _h(0xf0c443), _h(0xb392f0), _h(0x6fa4f5), _h(0x45cdd2), _h(0xf27fb9), _h(0x58cd88)],
      status: {
        'caries': _h(0xf0a050),
        'filled': _h(0x6aa8e6),
        'rct_need': _h(0xef6b5f),
        'rct': _h(0xa68cf0),
        'crown': _h(0xe0b940),
        'missing': _h(0x8fa3a7),
        'implant': _h(0x7fb4cf),
        'fracture': _h(0xd08a66),
      },
      dark: true,
      luxe: skin.darkOnly,
    );
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(covariant AppColors? other, double t) => t < .5 ? this : (other ?? this);
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
}

const kFont = 'IBMPlexSansArabic';

ThemeData buildTheme(AppColors c) {
  final scheme = ColorScheme(
    brightness: c.dark ? Brightness.dark : Brightness.light,
    primary: c.accent,
    onPrimary: c.accentInk,
    secondary: c.accent,
    onSecondary: c.accentInk,
    error: c.danger,
    onError: Colors.white,
    surface: c.surface,
    onSurface: c.ink,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: kFont);
  OutlineInputBorder ob(Color col, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: col, width: w));
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink, fontFamily: kFont),
    dividerColor: c.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: ob(c.lineStrong),
      enabledBorder: ob(c.lineStrong),
      focusedBorder: ob(c.accent, 2),
      hintStyle: TextStyle(color: c.muted, fontSize: 15),
      labelStyle: TextStyle(color: c.muted),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: c.surface, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF14282C),
      contentTextStyle: const TextStyle(color: Colors.white, fontFamily: kFont, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : c.lineStrong),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    datePickerTheme: DatePickerThemeData(backgroundColor: c.surface, surfaceTintColor: Colors.transparent),
    timePickerTheme: TimePickerThemeData(backgroundColor: c.surface),
    popupMenuTheme: PopupMenuThemeData(color: c.surface, surfaceTintColor: Colors.transparent),
  );
}
