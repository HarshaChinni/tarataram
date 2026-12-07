import 'package:material_ui/material_ui.dart';

export 'ids.dart';

String tr(BuildContext context, String en, String te) =>
    Localizations.localeOf(context).languageCode == 'te' ? te : en;

String localized(BuildContext context, String en, String te) {
  if (te.trim().isEmpty) return en;
  if (en.trim().isEmpty) return te;
  return tr(context, en, te);
}

const kolam = Color(0xffa23f29);
const cactus = Color(0xff426453);
const champagne = Color(0xfffff8ee);

ThemeData kitchenTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors =
      ColorScheme.fromSeed(
        seedColor: dark ? const Color(0xfff3ac90) : kolam,
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xffffb398) : kolam,
        secondary: dark ? const Color(0xffafd6bc) : cactus,
        surface: dark ? const Color(0xff211815) : champagne,
        surfaceContainerLow: dark
            ? const Color(0xff2c211d)
            : const Color(0xfffff2e3),
        surfaceContainerHighest: dark
            ? const Color(0xff48332e)
            : const Color(0xfff3e6d9),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    fontFamilyFallback: const ['Noto Sans Telugu'],
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: colors.surface,
      titleTextStyle: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
    cardTheme: CardThemeData(
      color: colors.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.primaryContainer,
      height: 70,
    ),
  );
}
