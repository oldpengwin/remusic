import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Light Mode — Brown/Green earth palette
// ─────────────────────────────────────────────────────────────────────────────
class AppColorsLight {
  AppColorsLight._();

  static const Color dark_walnut   = Color(0xFF582F0E);
  static const Color camel         = Color(0xFFA68A64);
  static const Color khaki         = Color(0xFFB6AD90);
  static const Color dry_sage      = Color(0xFFC2C5AA);
  static const Color pastel_green  = Color(0xFFA4AC86);
  static const Color dusty_olive   = Color(0xFF656D4A);
  static const Color ebony         = Color(0xFF414833);
  static const Color charcoal      = Color(0xFF333D29);
  static const Color accent_red    = Color(0xFFA51C3E);

  // Semantic aliases
  static const Color bg            = dry_sage;
  static const Color text1         = charcoal;
  static const Color text2         = ebony;
  static const Color text3         = Color(0xFF7F4F24);
  static const Color text4         = Color(0xFF936639);
  static const Color accent        = dusty_olive;
  static const Color switch_on     = dusty_olive;
  static const Color card_bg       = Color(0xCCC2C5AA);   // ~80% alpha
  static const Color input_bg      = khaki;
  static const Color border        = Color(0x88A4AC86);   // ~53% alpha
  static const Color delete_red    = accent_red;
  static const Color keep_green    = dusty_olive;
  static const Color logo_bg       = khaki;
  static const Color logo_note     = ebony;
  static const Color tab_bg        = Color(0xCCA4AC86);
  static const Color tab_active    = ebony;

  // Song card — always dark regardless of app theme (dark card on light bg)
  static const Color card_dark_bg  = charcoal;
  static const Color card_dark_t1  = dry_sage;
  static const Color card_dark_t2  = pastel_green;
  static const Color card_dark_t3  = Color(0xFF936639);

  // Glow overlays for swipe feedback
  static const Color glow_delete   = Color(0x8CA51C3E);   // red, 55% alpha
  static const Color glow_keep     = Color(0x8C656D4A);   // olive, 55% alpha

  // Nostalgia badge
  static const Color nostalgia_bg  = Color(0xFF7F4F24);
  static const Color nostalgia_fg  = dry_sage;

  // Loved badge
  static const Color loved_bg      = Color(0x40A51C3E);   // 25% red
  static const Color loved_border  = Color(0x66A51C3E);   // 40% red
  static const Color loved_fg      = Color(0xFFFFAABB);

  // Progress / stats
  static const Color progress_track  = khaki;
  static const Color progress_fill   = dusty_olive;
  static const Color progress_card   = dusty_olive;

  // Upgrade / premium
  static const Color upgrade_bg      = dusty_olive;
  static const Color upgrade_fg      = dry_sage;
  static const Color upgrade_sub     = pastel_green;

  // Achievement pills
  static const Color achievement_bg  = pastel_green;
  static const Color achievement_fg  = charcoal;
}

// ─────────────────────────────────────────────────────────────────────────────
// Dark Mode — Deep space / purple-blue palette
// ─────────────────────────────────────────────────────────────────────────────
class AppColorsDark {
  AppColorsDark._();

  static const Color deep_purple   = Color(0xFF3A2B43);
  static const Color muted_purple  = Color(0xFF574A63);
  static const Color ashy_purple   = Color(0xFF6A687A);
  static const Color rosy_granite  = Color(0xFF84828F);
  static const Color muted_blue    = Color(0xFF9FAEBE);
  static const Color blue_slate    = Color(0xFF536271);
  static const Color charcoal_blue = Color(0xFF3E4C5E);
  static const Color deep_space    = Color(0xFF2C3D55);
  static const Color accent_cyan   = Color(0xFF2AC8D6);

  // Semantic aliases
  static const Color bg            = deep_space;
  static const Color text1         = Color(0xFFE8E4F0);
  static const Color text2         = Color(0xFFC8C4D8);
  static const Color text3         = muted_blue;
  static const Color text4         = Color(0xFFB0ADB8);   // 4.6:1 WCAG AA pass
  static const Color accent        = accent_cyan;
  static const Color switch_on     = accent_cyan;
  static const Color card_bg       = Color(0xCC3E4C5E);
  static const Color input_bg      = charcoal_blue;
  static const Color border        = Color(0x88536271);
  static const Color delete_red    = Color(0xFFFF6B8A);
  static const Color keep_green    = accent_cyan;
  static const Color logo_bg       = rosy_granite;
  static const Color logo_note     = deep_space;
  static const Color tab_bg        = Color(0xCC3E4C5E);
  static const Color tab_active    = Color(0xFFE8E4F0);

  // Song card
  static const Color card_dark_bg  = deep_space;
  static const Color card_dark_t1  = Color(0xFFE8E4F0);
  static const Color card_dark_t2  = muted_blue;
  static const Color card_dark_t3  = ashy_purple;

  // Glow overlays
  static const Color glow_delete   = Color(0x8CFF6B8A);
  static const Color glow_keep     = Color(0x8C2AC8D6);

  // Nostalgia badge
  static const Color nostalgia_bg  = Color(0xFF574A63);
  static const Color nostalgia_fg  = Color(0xFFE8E4F0);

  // Loved badge
  static const Color loved_bg      = Color(0x40FF6B8A);
  static const Color loved_border  = Color(0x66FF6B8A);
  static const Color loved_fg      = Color(0xFFFFAABB);

  // Progress / stats
  static const Color progress_track  = charcoal_blue;
  static const Color progress_fill   = accent_cyan;
  static const Color progress_card   = charcoal_blue;

  // Upgrade / premium
  static const Color upgrade_bg      = charcoal_blue;
  static const Color upgrade_fg      = Color(0xFFE8E4F0);
  static const Color upgrade_sub     = muted_blue;

  // Achievement pills
  static const Color achievement_bg  = blue_slate;
  static const Color achievement_fg  = Color(0xFFE8E4F0);
}

// ─────────────────────────────────────────────────────────────────────────────
// Theme-aware helper — call with BuildContext anywhere in widget tree
// ─────────────────────────────────────────────────────────────────────────────
class AppColors {
  AppColors._();

  static bool _is_dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext ctx)            => _is_dark(ctx) ? AppColorsDark.bg            : AppColorsLight.bg;
  static Color text1(BuildContext ctx)         => _is_dark(ctx) ? AppColorsDark.text1         : AppColorsLight.text1;
  static Color text2(BuildContext ctx)         => _is_dark(ctx) ? AppColorsDark.text2         : AppColorsLight.text2;
  static Color text3(BuildContext ctx)         => _is_dark(ctx) ? AppColorsDark.text3         : AppColorsLight.text3;
  static Color text4(BuildContext ctx)         => _is_dark(ctx) ? AppColorsDark.text4         : AppColorsLight.text4;
  static Color accent(BuildContext ctx)        => _is_dark(ctx) ? AppColorsDark.accent        : AppColorsLight.accent;
  static Color card_bg(BuildContext ctx)       => _is_dark(ctx) ? AppColorsDark.card_bg       : AppColorsLight.card_bg;
  static Color input_bg(BuildContext ctx)      => _is_dark(ctx) ? AppColorsDark.input_bg      : AppColorsLight.input_bg;
  static Color border(BuildContext ctx)        => _is_dark(ctx) ? AppColorsDark.border        : AppColorsLight.border;
  static Color delete_red(BuildContext ctx)    => _is_dark(ctx) ? AppColorsDark.delete_red    : AppColorsLight.delete_red;
  static Color keep_green(BuildContext ctx)    => _is_dark(ctx) ? AppColorsDark.keep_green    : AppColorsLight.keep_green;
  static Color logo_bg(BuildContext ctx)       => _is_dark(ctx) ? AppColorsDark.logo_bg       : AppColorsLight.logo_bg;
  static Color logo_note(BuildContext ctx)     => _is_dark(ctx) ? AppColorsDark.logo_note     : AppColorsLight.logo_note;
  static Color tab_bg(BuildContext ctx)        => _is_dark(ctx) ? AppColorsDark.tab_bg        : AppColorsLight.tab_bg;
  static Color tab_active(BuildContext ctx)    => _is_dark(ctx) ? AppColorsDark.tab_active    : AppColorsLight.tab_active;
  static Color card_dark_bg(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.card_dark_bg  : AppColorsLight.card_dark_bg;
  static Color card_dark_t1(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.card_dark_t1  : AppColorsLight.card_dark_t1;
  static Color card_dark_t2(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.card_dark_t2  : AppColorsLight.card_dark_t2;
  static Color card_dark_t3(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.card_dark_t3  : AppColorsLight.card_dark_t3;
  static Color glow_delete(BuildContext ctx)   => _is_dark(ctx) ? AppColorsDark.glow_delete   : AppColorsLight.glow_delete;
  static Color glow_keep(BuildContext ctx)     => _is_dark(ctx) ? AppColorsDark.glow_keep     : AppColorsLight.glow_keep;
  static Color switch_on(BuildContext ctx)     => _is_dark(ctx) ? AppColorsDark.switch_on     : AppColorsLight.switch_on;
  static Color nostalgia_bg(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.nostalgia_bg  : AppColorsLight.nostalgia_bg;
  static Color nostalgia_fg(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.nostalgia_fg  : AppColorsLight.nostalgia_fg;
  static Color loved_bg(BuildContext ctx)      => _is_dark(ctx) ? AppColorsDark.loved_bg      : AppColorsLight.loved_bg;
  static Color loved_border(BuildContext ctx)  => _is_dark(ctx) ? AppColorsDark.loved_border  : AppColorsLight.loved_border;
  static Color loved_fg(BuildContext ctx)      => _is_dark(ctx) ? AppColorsDark.loved_fg      : AppColorsLight.loved_fg;
  static Color progress_track(BuildContext ctx)=> _is_dark(ctx) ? AppColorsDark.progress_track: AppColorsLight.progress_track;
  static Color progress_fill(BuildContext ctx) => _is_dark(ctx) ? AppColorsDark.progress_fill : AppColorsLight.progress_fill;
  static Color progress_card(BuildContext ctx) => _is_dark(ctx) ? AppColorsDark.progress_card : AppColorsLight.progress_card;
  static Color upgrade_bg(BuildContext ctx)    => _is_dark(ctx) ? AppColorsDark.upgrade_bg    : AppColorsLight.upgrade_bg;
  static Color upgrade_fg(BuildContext ctx)    => _is_dark(ctx) ? AppColorsDark.upgrade_fg    : AppColorsLight.upgrade_fg;
  static Color upgrade_sub(BuildContext ctx)   => _is_dark(ctx) ? AppColorsDark.upgrade_sub   : AppColorsLight.upgrade_sub;
  static Color achievement_bg(BuildContext ctx)=> _is_dark(ctx) ? AppColorsDark.achievement_bg: AppColorsLight.achievement_bg;
  static Color achievement_fg(BuildContext ctx)=> _is_dark(ctx) ? AppColorsDark.achievement_fg: AppColorsLight.achievement_fg;
}