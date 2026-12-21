import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'app_tokens.dart';

/// One theme builder for both modes; the palette supplies the differences.
ThemeData _build_theme({
  required Brightness brightness,
  required Color bg,
  required Color surface,
  required Color surfaceAlt,
  required Color ink,
  required Color inkMuted,
  required Color accent,
  required Color accentOn,
  required Color positive,
  required Color negative,
  required Color line,
  required Color lineStrong,
  required Color inputBg,
  required Color cardBg,
  required Color border,
}) {
  final scheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: accentOn,
    secondary: positive,
    onSecondary: Colors.white,
    error: negative,
    onError: Colors.white,
    surface: surface,
    onSurface: ink,
    surfaceContainer: surfaceAlt,
    onSurfaceVariant: inkMuted,
    outline: line,
    outlineVariant: lineStrong,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: ink,
    onInverseSurface: bg,
    inversePrimary: accent,
  );

  final baseText = TextTheme(
    displayLarge: TextStyle(
      fontFamily: AppTextStyles.displayFamily,
      fontSize: 44,
      height: 1.04,
      fontWeight: FontWeight.w500,
      color: ink,
      letterSpacing: -0.6,
    ),
    displayMedium: TextStyle(
      fontFamily: AppTextStyles.displayFamily,
      fontSize: 34,
      height: 1.08,
      fontWeight: FontWeight.w500,
      color: ink,
      letterSpacing: -0.4,
    ),
    displaySmall: TextStyle(
      fontFamily: AppTextStyles.displayFamily,
      fontSize: 26,
      height: 1.14,
      fontWeight: FontWeight.w500,
      color: ink,
    ),
    headlineLarge: TextStyle(
      fontFamily: AppTextStyles.displayFamily,
      fontSize: 24,
      height: 1.16,
      fontWeight: FontWeight.w500,
      color: ink,
    ),
    headlineMedium: TextStyle(
      fontFamily: AppTextStyles.displayFamily,
      fontSize: 21,
      height: 1.18,
      fontWeight: FontWeight.w500,
      color: ink,
    ),
    headlineSmall: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 17,
      height: 1.25,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    titleLarge: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 17,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
    titleMedium: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 15,
      height: 1.35,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
    titleSmall: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 13,
      height: 1.35,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
    bodyLarge: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 17,
      height: 1.5,
      color: inkMuted,
    ),
    bodyMedium: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 15,
      height: 1.5,
      color: inkMuted,
    ),
    bodySmall: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 13,
      height: 1.45,
      color: inkMuted,
    ),
    labelLarge: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 14,
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    labelMedium: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 12,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: inkMuted,
    ),
    labelSmall: TextStyle(
      fontFamily: AppTextStyles.textFamily,
      fontSize: 11,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: inkMuted,
      letterSpacing: 0.4,
    ),
  );

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.lg),
    side: BorderSide(color: border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppTextStyles.textFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    textTheme: baseText,
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        statusBarBrightness:
            brightness == Brightness.dark ? Brightness.dark : Brightness.light,
      ),
    ),
    cardTheme: CardThemeData(
      color: cardBg,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: rounded,
    ),
    dividerTheme: DividerThemeData(
      color: line,
      thickness: 1,
      space: 1,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: accentOn,
        elevation: 0,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        textStyle: TextStyle(
          fontFamily: AppTextStyles.textFamily,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: Colors.transparent,
        minimumSize: const Size(double.infinity, 52),
        side: BorderSide(color: lineStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        textStyle: TextStyle(
          fontFamily: AppTextStyles.textFamily,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent,
        minimumSize: const Size(48, 48),
        textStyle: TextStyle(
          fontFamily: AppTextStyles.textFamily,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: line, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: line, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: negative, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: negative, width: 1.5),
      ),
      hintStyle: TextStyle(
        fontFamily: AppTextStyles.textFamily,
        fontSize: 15,
        color: inkFaintFor(brightness),
      ),
      labelStyle: TextStyle(
        fontFamily: AppTextStyles.textFamily,
        fontSize: 14,
        color: inkMuted,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: accent,
      inactiveTrackColor: line,
      thumbColor: accent,
      overlayColor: accent.withValues(alpha: 0.12),
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accentOn;
        return inkMuted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accent;
        return surfaceAlt;
      }),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      side: BorderSide(color: lineStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accent;
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(accentOn),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: surface,
      modalBarrierColor: Colors.black.withValues(alpha: 0.55),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      showDragHandle: true,
      dragHandleColor: lineStrong,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: TextStyle(
        fontFamily: AppTextStyles.textFamily,
        fontSize: 14,
        color: bg,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}

/// Hint ink, kept separate so the theme builder does not need a context.
Color inkFaintFor(Brightness brightness) =>
    brightness == Brightness.dark
        ? AppColorsDark.inkFaint
        : AppColorsLight.inkFaint;

ThemeData build_light_theme() => _build_theme(
      brightness: Brightness.light,
      bg: AppColorsLight.bg,
      surface: AppColorsLight.surface,
      surfaceAlt: AppColorsLight.surfaceAlt,
      ink: AppColorsLight.ink,
      inkMuted: AppColorsLight.inkMuted,
      accent: AppColorsLight.accent,
      accentOn: AppColorsLight.accentOn,
      positive: AppColorsLight.positive,
      negative: AppColorsLight.negative,
      line: AppColorsLight.line,
      lineStrong: AppColorsLight.lineStrong,
      inputBg: AppColorsLight.surfaceAlt,
      cardBg: AppColorsLight.surface,
      border: AppColorsLight.line,
    );

ThemeData build_dark_theme() => _build_theme(
      brightness: Brightness.dark,
      bg: AppColorsDark.bg,
      surface: AppColorsDark.surface,
      surfaceAlt: AppColorsDark.surfaceAlt,
      ink: AppColorsDark.ink,
      inkMuted: AppColorsDark.inkMuted,
      accent: AppColorsDark.accent,
      accentOn: AppColorsDark.accentOn,
      positive: AppColorsDark.positive,
      negative: AppColorsDark.negative,
      line: AppColorsDark.line,
      lineStrong: AppColorsDark.lineStrong,
      inputBg: AppColorsDark.surfaceAlt,
      cardBg: AppColorsDark.surface,
      border: AppColorsDark.line,
    );
