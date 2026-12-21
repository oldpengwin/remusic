import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// ReMusic colour system.
//
// Light: "paper sleeve" — warm paper, ink and the brand's crimson.
// Dark:  "dark booth"  — blue-black, bone text and the brand's cyan.
//
// Brand commitments remain the source of the values: the three old earth and
// deep-space palette entries are kept as aliases so older screens keep working
// while the new surfaces migrate to the semantic tokens.
// ─────────────────────────────────────────────────────────────────────────────

class AppColorsLight {
  AppColorsLight._();

  // Brand-supporting earth tones (kept from the brand guideline).
  static const Color dark_walnut = Color(0xFF582F0E);
  static const Color camel = Color(0xFFA68A64);
  static const Color khaki = Color(0xFFB6AD90);
  static const Color dry_sage = Color(0xFFC2C5AA);
  static const Color pastel_green = Color(0xFFA4AC86);
  static const Color dusty_olive = Color(0xFF656D4A);
  static const Color ebony = Color(0xFF414833);
  static const Color charcoal = Color(0xFF20241D);
  static const Color accent_red = Color(0xFFA51C3E);

  // Semantic tokens.
  static const Color bg = Color(0xFFF3EFE3);
  static const Color surface = Color(0xFFFBF8EF);
  static const Color surfaceAlt = Color(0xFFE7E5D5);
  static const Color raised = Color(0xFFFFFDF8);
  static const Color ink = Color(0xFF1F241C);
  static const Color inkMuted = Color(0xFF5F6353);
  static const Color inkFaint = Color(0xFF686B55);
  static const Color accent = accent_red;
  static const Color accentOn = Color(0xFFFFF8F2);
  static const Color accentSoft = Color(0x1FA51C3E);
  static const Color accentBorder = Color(0x66A51C3E);
  static const Color positive = Color(0xFF48644B);
  static const Color positiveSoft = Color(0x1F48644B);
  static const Color negative = accent_red;
  static const Color warning = Color(0xFF9A6516);
  static const Color line = Color(0x1A1F241C);
  static const Color lineStrong = Color(0x331F241C);
  static const Color windowTint = Color(0x14A51C3E);

  // Compatibility tokens used by old widgets while they migrate.
  static const Color text1 = ink;
  static const Color text2 = Color(0xFF363D30);
  static const Color text3 = inkMuted;
  static const Color text4 = inkFaint;
  static const Color switch_on = accent;
  static const Color card_bg = surface;
  static const Color input_bg = surfaceAlt;
  static const Color border = line;
  static const Color delete_red = negative;
  static const Color keep_green = positive;
  static const Color logo_bg = Color(0xFFB6AD90);
  static const Color logo_note = Color(0xFF414833);
  static const Color tab_bg = surface;
  static const Color tab_active = accent;

  // Sleeve card — always the dark listening surface, even on paper day mode.
  static const Color card_dark_bg = Color(0xFF1B211D);
  static const Color card_dark_t1 = Color(0xFFF4F1E8);
  static const Color card_dark_t2 = Color(0xFFC3C8B7);
  static const Color card_dark_t3 = Color(0xFF929A86);

  static const Color glow_delete = Color(0x99A51C3E);
  static const Color glow_keep = Color(0x9948644B);
  static const Color nostalgia_bg = Color(0xFFE4D9C4);
  static const Color nostalgia_fg = Color(0xFF414833);
  static const Color loved_bg = Color(0x33A51C3E);
  static const Color loved_border = Color(0x66A51C3E);
  static const Color loved_fg = Color(0xFF8E1734);

  static const Color progress_track = surfaceAlt;
  static const Color progress_fill = accent;
  static const Color progress_card = surface;
  static const Color upgrade_bg = Color(0xFF2B3528);
  static const Color upgrade_fg = Color(0xFFF3EFE3);
  static const Color upgrade_sub = Color(0xFFC2C5AA);
  static const Color achievement_bg = Color(0xFFE4E8D8);
  static const Color achievement_fg = Color(0xFF20241D);
}

class AppColorsDark {
  AppColorsDark._();

  // Brand-supporting deep-space tones.
  static const Color deep_purple = Color(0xFF3A2B43);
  static const Color muted_purple = Color(0xFF574A63);
  static const Color ashy_purple = Color(0xFF6A687A);
  static const Color rosy_granite = Color(0xFF84828F);
  static const Color muted_blue = Color(0xFF9FAEBE);
  static const Color blue_slate = Color(0xFF536271);
  static const Color charcoal_blue = Color(0xFF3E4C5E);
  static const Color deep_space = Color(0xFF2C3D55);
  static const Color accent_cyan = Color(0xFF2AC8D6);

  // Semantic tokens.
  static const Color bg = Color(0xFF0C1115);
  static const Color surface = Color(0xFF141B21);
  static const Color surfaceAlt = Color(0xFF1D272F);
  static const Color raised = Color(0xFF222E37);
  static const Color ink = Color(0xFFF1EEE5);
  static const Color inkMuted = Color(0xFFA3AFB5);
  static const Color inkFaint = Color(0xFF85939A);
  static const Color accent = accent_cyan;
  static const Color accentOn = Color(0xFF062126);
  static const Color accentSoft = Color(0x242AC8D6);
  static const Color accentBorder = Color(0x662AC8D6);
  static const Color positive = Color(0xFF66D6B0);
  static const Color positiveSoft = Color(0x2466D6B0);
  static const Color negative = Color(0xFFFF7F98);
  static const Color warning = Color(0xFFF4C36A);
  static const Color line = Color(0x17F1EEE5);
  static const Color lineStrong = Color(0x33F1EEE5);
  static const Color windowTint = Color(0x142AC8D6);

  // Compatibility tokens.
  static const Color text1 = ink;
  static const Color text2 = Color(0xFFC9D0D0);
  static const Color text3 = inkMuted;
  static const Color text4 = inkFaint;
  static const Color switch_on = accent;
  static const Color card_bg = surface;
  static const Color input_bg = surfaceAlt;
  static const Color border = line;
  static const Color delete_red = negative;
  static const Color keep_green = positive;
  static const Color logo_bg = Color(0xFF84828F);
  static const Color logo_note = Color(0xFF2C3D55);
  static const Color tab_bg = surface;
  static const Color tab_active = accent;

  static const Color card_dark_bg = surface;
  static const Color card_dark_t1 = ink;
  static const Color card_dark_t2 = inkMuted;
  static const Color card_dark_t3 = inkFaint;

  static const Color glow_delete = Color(0x99FF7F98);
  static const Color glow_keep = Color(0x992AC8D6);
  static const Color nostalgia_bg = Color(0xFF293748);
  static const Color nostalgia_fg = Color(0xFF9FAEBE);
  static const Color loved_bg = Color(0x33FF7F98);
  static const Color loved_border = Color(0x66FF7F98);
  static const Color loved_fg = Color(0xFFFFB1C0);

  static const Color progress_track = surfaceAlt;
  static const Color progress_fill = accent;
  static const Color progress_card = surfaceAlt;
  static const Color upgrade_bg = Color(0xFF1E2E34);
  static const Color upgrade_fg = Color(0xFFF1EEE5);
  static const Color upgrade_sub = Color(0xFFA3AFB5);
  static const Color achievement_bg = Color(0xFF1E2E34);
  static const Color achievement_fg = Color(0xFFF1EEE5);
}

// ─────────────────────────────────────────────────────────────────────────────
// Theme-aware helper. Semantic additions are preferred for new work.
// ─────────────────────────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color _theme(BuildContext ctx, Color light, Color dark) =>
      isDark(ctx) ? dark : light;

  static Color bg(BuildContext ctx) => _theme(ctx, AppColorsLight.bg, AppColorsDark.bg);
  static Color surface(BuildContext ctx) => _theme(ctx, AppColorsLight.surface, AppColorsDark.surface);
  static Color surfaceAlt(BuildContext ctx) => _theme(ctx, AppColorsLight.surfaceAlt, AppColorsDark.surfaceAlt);
  static Color raised(BuildContext ctx) => _theme(ctx, AppColorsLight.raised, AppColorsDark.raised);
  static Color ink(BuildContext ctx) => _theme(ctx, AppColorsLight.ink, AppColorsDark.ink);
  static Color inkMuted(BuildContext ctx) => _theme(ctx, AppColorsLight.inkMuted, AppColorsDark.inkMuted);
  static Color inkFaint(BuildContext ctx) => _theme(ctx, AppColorsLight.inkFaint, AppColorsDark.inkFaint);
  static Color accent(BuildContext ctx) => _theme(ctx, AppColorsLight.accent, AppColorsDark.accent);
  static Color accentOn(BuildContext ctx) => _theme(ctx, AppColorsLight.accentOn, AppColorsDark.accentOn);
  static Color accentSoft(BuildContext ctx) => _theme(ctx, AppColorsLight.accentSoft, AppColorsDark.accentSoft);
  static Color accentBorder(BuildContext ctx) => _theme(ctx, AppColorsLight.accentBorder, AppColorsDark.accentBorder);
  static Color positive(BuildContext ctx) => _theme(ctx, AppColorsLight.positive, AppColorsDark.positive);
  static Color positiveSoft(BuildContext ctx) => _theme(ctx, AppColorsLight.positiveSoft, AppColorsDark.positiveSoft);
  static Color negative(BuildContext ctx) => _theme(ctx, AppColorsLight.negative, AppColorsDark.negative);
  static Color warning(BuildContext ctx) => _theme(ctx, AppColorsLight.warning, AppColorsDark.warning);
  static Color line(BuildContext ctx) => _theme(ctx, AppColorsLight.line, AppColorsDark.line);
  static Color lineStrong(BuildContext ctx) => _theme(ctx, AppColorsLight.lineStrong, AppColorsDark.lineStrong);

  // Compatibility helper names.
  static Color text1(BuildContext ctx) => ink(ctx);
  static Color text2(BuildContext ctx) => _theme(ctx, AppColorsLight.text2, AppColorsDark.text2);
  static Color text3(BuildContext ctx) => inkMuted(ctx);
  static Color text4(BuildContext ctx) => inkFaint(ctx);
  static Color card_bg(BuildContext ctx) => surface(ctx);
  static Color input_bg(BuildContext ctx) => surfaceAlt(ctx);
  static Color border(BuildContext ctx) => line(ctx);
  static Color delete_red(BuildContext ctx) => negative(ctx);
  static Color keep_green(BuildContext ctx) => positive(ctx);
  static Color logo_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.logo_bg, AppColorsDark.logo_bg);
  static Color logo_note(BuildContext ctx) => _theme(ctx, AppColorsLight.logo_note, AppColorsDark.logo_note);
  static Color tab_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.tab_bg, AppColorsDark.tab_bg);
  static Color tab_active(BuildContext ctx) => accent(ctx);
  static Color card_dark_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.card_dark_bg, AppColorsDark.card_dark_bg);
  static Color card_dark_t1(BuildContext ctx) => _theme(ctx, AppColorsLight.card_dark_t1, AppColorsDark.card_dark_t1);
  static Color card_dark_t2(BuildContext ctx) => _theme(ctx, AppColorsLight.card_dark_t2, AppColorsDark.card_dark_t2);
  static Color card_dark_t3(BuildContext ctx) => _theme(ctx, AppColorsLight.card_dark_t3, AppColorsDark.card_dark_t3);
  static Color glow_delete(BuildContext ctx) => _theme(ctx, AppColorsLight.glow_delete, AppColorsDark.glow_delete);
  static Color glow_keep(BuildContext ctx) => _theme(ctx, AppColorsLight.glow_keep, AppColorsDark.glow_keep);
  static Color switch_on(BuildContext ctx) => accent(ctx);
  static Color nostalgia_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.nostalgia_bg, AppColorsDark.nostalgia_bg);
  static Color nostalgia_fg(BuildContext ctx) => _theme(ctx, AppColorsLight.nostalgia_fg, AppColorsDark.nostalgia_fg);
  static Color loved_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.loved_bg, AppColorsDark.loved_bg);
  static Color loved_border(BuildContext ctx) => _theme(ctx, AppColorsLight.loved_border, AppColorsDark.loved_border);
  static Color loved_fg(BuildContext ctx) => _theme(ctx, AppColorsLight.loved_fg, AppColorsDark.loved_fg);
  static Color progress_track(BuildContext ctx) => _theme(ctx, AppColorsLight.progress_track, AppColorsDark.progress_track);
  static Color progress_fill(BuildContext ctx) => accent(ctx);
  static Color progress_card(BuildContext ctx) => _theme(ctx, AppColorsLight.progress_card, AppColorsDark.progress_card);
  static Color upgrade_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.upgrade_bg, AppColorsDark.upgrade_bg);
  static Color upgrade_fg(BuildContext ctx) => _theme(ctx, AppColorsLight.upgrade_fg, AppColorsDark.upgrade_fg);
  static Color upgrade_sub(BuildContext ctx) => _theme(ctx, AppColorsLight.upgrade_sub, AppColorsDark.upgrade_sub);
  static Color achievement_bg(BuildContext ctx) => _theme(ctx, AppColorsLight.achievement_bg, AppColorsDark.achievement_bg);
  static Color achievement_fg(BuildContext ctx) => _theme(ctx, AppColorsLight.achievement_fg, AppColorsDark.achievement_fg);
}
