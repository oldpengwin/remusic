import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

// ─────────────────────────────────────────────────────────────────────────────
// build_light_theme / build_dark_theme are the two entry points.
// Called once in app.dart — never call Theme.of(context).copyWith() elsewhere.
// All component themes are defined here so widgets stay clean.
// ─────────────────────────────────────────────────────────────────────────────

ThemeData build_light_theme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Monomakh',
      brightness: Brightness.light,

      colorScheme: const ColorScheme.light(
        surface:          AppColorsLight.bg,
        surfaceContainer: AppColorsLight.card_bg,
        primary:          AppColorsLight.dusty_olive,
        onPrimary:        AppColorsLight.dry_sage,
        secondary:        AppColorsLight.camel,
        onSecondary:      AppColorsLight.charcoal,
        error:            AppColorsLight.accent_red,
        onError:          Colors.white,
        onSurface:        AppColorsLight.charcoal,
        outline:          AppColorsLight.border,
      ),

      scaffoldBackgroundColor: AppColorsLight.bg,

      // Status bar: dark icons on light background
      appBarTheme: const AppBarTheme(
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor:            Colors.transparent,
          statusBarIconBrightness:   Brightness.dark,
          statusBarBrightness:       Brightness.light,
        ),
        backgroundColor:  Colors.transparent,
        elevation:        0,
        scrolledUnderElevation: 0,
      ),

      // ElevatedButton maps to our primary btn_primary style
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor:   AppColorsLight.dusty_olive,
          foregroundColor:   AppColorsLight.dry_sage,
          minimumSize:       const Size(double.infinity, AppDimensions.btn_height),
          shape:             RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
          ),
          elevation:         0,
          textStyle: const TextStyle(
            fontFamily:   'Monomakh',
            fontSize:     AppDimensions.btn_font,
          ),
        ),
      ),

      // OutlinedButton maps to btn_secondary
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor:   AppColorsLight.charcoal,
          backgroundColor:   AppColorsLight.camel,
          minimumSize:       const Size(double.infinity, AppDimensions.btn_height),
          shape:             RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
          ),
          side:              BorderSide.none,
          elevation:         0,
          textStyle: const TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   AppDimensions.btn_font,
          ),
        ),
      ),

      // TextButton — inline text actions (disconnect, maybe later, links)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColorsLight.text4,
          textStyle: const TextStyle(
            fontFamily:      'Monomakh',
            fontSize:        14,
            decoration:      TextDecoration.underline,
          ),
          minimumSize: const Size(AppDimensions.touch_min, AppDimensions.touch_min),
        ),
      ),

      // Switch (settings toggles)
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColorsLight.switch_on;
          }
          return AppColorsLight.khaki;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      // Slider (discover tab weight sliders)
      sliderTheme: SliderThemeData(
        activeTrackColor:   AppColorsLight.dusty_olive,
        inactiveTrackColor: AppColorsLight.khaki,
        thumbColor:         AppColorsLight.dusty_olive,
        overlayColor:       AppColorsLight.dusty_olive.withValues(alpha: 0.15),
        trackHeight:        AppDimensions.slider_track_h,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: AppDimensions.slider_thumb / 2,
        ),
      ),

      // Card — used for stat cards, settings groups, discover cards
      cardTheme: CardThemeData(
        color:        AppColorsLight.card_bg,
        elevation:    0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColorsLight.border, width: 0.5),
        ),
        margin: EdgeInsets.zero,
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color:     AppColorsLight.border,
        thickness: 0.5,
        space:     0,
      ),

      // ListTile — settings rows
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 12,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppDimensions.card_padding_h,
          vertical:   8,
        ),
        minLeadingWidth: AppDimensions.settings_icon_size,
      ),

      // TextField — Last.fm API key input
      inputDecorationTheme: InputDecorationTheme(
        filled:           true,
        fillColor:        AppColorsLight.input_bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsLight.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsLight.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsLight.dusty_olive, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsLight.accent_red, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: const TextStyle(
          fontFamily: 'Monomakh',
          fontSize:   14,
          color:      AppColorsLight.text4,
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Monomakh',
          fontSize:   14,
          color:      AppColorsLight.text3,
        ),
      ),

      // Bottom navigation — we use a custom tab bar widget, but this
      // covers any Material nav bar that might appear
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor:     AppColorsLight.tab_bg,
        selectedItemColor:   AppColorsLight.tab_active,
        unselectedItemColor: AppColorsLight.text4,
        elevation:           0,
        type:                BottomNavigationBarType.fixed,
      ),

      // Checkbox — not used in main flow but included for completeness
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColorsLight.dusty_olive;
          return Colors.transparent;
        }),
        side: const BorderSide(color: AppColorsLight.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      // Page transitions — handled by go_router, this is fallback
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS:     CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
        },
      ),

      textTheme: _build_text_theme(AppColorsLight.text1),
    );

// ─────────────────────────────────────────────────────────────────────────────

ThemeData build_dark_theme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Monomakh',
      brightness: Brightness.dark,

      colorScheme: const ColorScheme.dark(
        surface:          AppColorsDark.bg,
        surfaceContainer: AppColorsDark.card_bg,
        primary:          AppColorsDark.accent_cyan,
        onPrimary:        AppColorsDark.deep_space,
        secondary:        AppColorsDark.muted_purple,
        onSecondary:      AppColorsDark.text1,
        error:            AppColorsDark.delete_red,
        onError:          Colors.white,
        onSurface:        AppColorsDark.text1,
        outline:          AppColorsDark.border,
      ),

      scaffoldBackgroundColor: AppColorsDark.bg,

      appBarTheme: const AppBarTheme(
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor:          Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness:     Brightness.dark,
        ),
        backgroundColor:  Colors.transparent,
        elevation:        0,
        scrolledUnderElevation: 0,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColorsDark.accent_cyan,
          foregroundColor: AppColorsDark.deep_space,
          minimumSize:     const Size(double.infinity, AppDimensions.btn_height),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
          ),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   AppDimensions.btn_font,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColorsDark.text2,
          backgroundColor: AppColorsDark.input_bg,
          minimumSize:     const Size(double.infinity, AppDimensions.btn_height),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
          ),
          side:      BorderSide.none,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   AppDimensions.btn_font,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColorsDark.text4,
          textStyle: const TextStyle(
            fontFamily:  'Monomakh',
            fontSize:    14,
            decoration:  TextDecoration.underline,
          ),
          minimumSize: const Size(AppDimensions.touch_min, AppDimensions.touch_min),
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColorsDark.switch_on;
          return AppColorsDark.blue_slate;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      sliderTheme: SliderThemeData(
        activeTrackColor:   AppColorsDark.accent_cyan,
        inactiveTrackColor: AppColorsDark.charcoal_blue,
        thumbColor:         AppColorsDark.accent_cyan,
        overlayColor:       AppColorsDark.accent_cyan.withValues(alpha: 0.15),
        trackHeight:        AppDimensions.slider_track_h,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: AppDimensions.slider_thumb / 2,
        ),
      ),

      cardTheme: CardThemeData(
        color:     AppColorsDark.card_bg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColorsDark.border, width: 0.5),
        ),
        margin: EdgeInsets.zero,
      ),

      dividerTheme: const DividerThemeData(
        color:     AppColorsDark.border,
        thickness: 0.5,
        space:     0,
      ),

      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 12,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppDimensions.card_padding_h,
          vertical:   8,
        ),
        minLeadingWidth: AppDimensions.settings_icon_size,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled:    true,
        fillColor: AppColorsDark.input_bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsDark.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsDark.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsDark.accent_cyan, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColorsDark.delete_red, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: const TextStyle(
          fontFamily: 'Monomakh',
          fontSize:   14,
          color:      AppColorsDark.text4,
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Monomakh',
          fontSize:   14,
          color:      AppColorsDark.text3,
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor:     AppColorsDark.tab_bg,
        selectedItemColor:   AppColorsDark.tab_active,
        unselectedItemColor: AppColorsDark.text4,
        elevation:           0,
        type:                BottomNavigationBarType.fixed,
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColorsDark.accent_cyan;
          return Colors.transparent;
        }),
        side: const BorderSide(color: AppColorsDark.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS:     CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
        },
      ),

      textTheme: _build_text_theme(AppColorsDark.text1),
    );

// ─────────────────────────────────────────────────────────────────────────────
// Shared text theme — same scale, colour injected per theme
// ─────────────────────────────────────────────────────────────────────────────

TextTheme _build_text_theme(Color base) => TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Monomakh', fontSize: 36,
        fontWeight: FontWeight.w500, color: base, height: 1.2,
      ),
      displayMedium: TextStyle(
        fontFamily: 'Monomakh', fontSize: 26,
        fontWeight: FontWeight.w500, color: base, height: 1.3,
      ),
      displaySmall: TextStyle(
        fontFamily: 'Monomakh', fontSize: 20,
        fontWeight: FontWeight.w500, color: base, height: 1.4,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Monomakh', fontSize: 16,
        fontWeight: FontWeight.w500, color: base, height: 1.4,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'Monomakh', fontSize: 14,
        fontWeight: FontWeight.w500, color: base, height: 1.4,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Monomakh', fontSize: 17,
        color: base, height: 1.6,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Monomakh', fontSize: 15,
        color: base, height: 1.6,
      ),
      bodySmall: TextStyle(
        fontFamily: 'Monomakh', fontSize: 13,
        color: base, height: 1.5,
      ),
      labelLarge: TextStyle(
        fontFamily: 'Monomakh', fontSize: 18,
        color: base, height: 1.0,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Monomakh', fontSize: 14,
        color: base, height: 1.0,
      ),
      labelSmall: TextStyle(
        fontFamily: 'Monomakh', fontSize: 12,
        color: base, height: 1.0,
      ),
    );
