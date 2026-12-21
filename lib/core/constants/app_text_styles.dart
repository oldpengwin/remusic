import 'package:flutter/material.dart';
import 'app_colors.dart';

/// ReMusic typography. Monomakh carries the editorial voice; Inter does the
/// working UI. All colour comes from the active theme through AppColors.
class AppTextStyles {
  AppTextStyles._();

  static const String displayFamily = 'Monomakh';
  static const String textFamily = 'Inter';

  static TextStyle _inter(
    BuildContext ctx, {
    double size = 15,
    double height = 1.4,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: textFamily,
        fontSize: size,
        height: height,
        fontWeight: weight,
        color: color ?? AppColors.ink(ctx),
        letterSpacing: letterSpacing,
      );

  static TextStyle _display(
    BuildContext ctx, {
    double size = 32,
    double height = 1.12,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: displayFamily,
        fontSize: size,
        height: height,
        fontWeight: weight,
        color: color ?? AppColors.ink(ctx),
        letterSpacing: letterSpacing,
      );

  // ── Display / headings ───────────────────────────────────────────────────
  static TextStyle display(BuildContext ctx) =>
      _display(ctx, size: 42, height: 1.04, letterSpacing: -0.6);

  static TextStyle h1(BuildContext ctx) =>
      _display(ctx, size: 34, height: 1.08, letterSpacing: -0.4);

  static TextStyle h2(BuildContext ctx) =>
      _display(ctx, size: 26, height: 1.14, letterSpacing: -0.2);

  static TextStyle h3(BuildContext ctx) =>
      _display(ctx, size: 21, height: 1.18);

  static TextStyle h4(BuildContext ctx) =>
      _display(ctx, size: 17, height: 1.22);

  // ── Body ─────────────────────────────────────────────────────────────────
  static TextStyle body_large(BuildContext ctx) => _inter(
        ctx,
        size: 17,
        height: 1.5,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle body(BuildContext ctx) => _inter(
        ctx,
        size: 15,
        height: 1.5,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle body_small(BuildContext ctx) => _inter(
        ctx,
        size: 13,
        height: 1.45,
        color: AppColors.inkMuted(ctx),
      );

  // ── Labels ───────────────────────────────────────────────────────────────
  static TextStyle label_large(BuildContext ctx) => _inter(
        ctx,
        size: 16,
        weight: FontWeight.w600,
        height: 1.25,
      );

  static TextStyle label(BuildContext ctx) => _inter(
        ctx,
        size: 14,
        weight: FontWeight.w600,
        height: 1.3,
      );

  static TextStyle label_small(BuildContext ctx) => _inter(
        ctx,
        size: 12,
        weight: FontWeight.w600,
        height: 1.3,
        color: AppColors.inkMuted(ctx),
      );

  // ── Specialised ──────────────────────────────────────────────────────────
  static TextStyle counter(BuildContext ctx) => _display(
        ctx,
        size: 42,
        height: 1,
        color: AppColors.ink(ctx),
      );

  static TextStyle counter_suffix(BuildContext ctx) => _inter(
        ctx,
        size: 18,
        weight: FontWeight.w500,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle countdown_large(BuildContext ctx) => TextStyle(
        fontFamily: displayFamily,
        fontSize: 64,
        fontWeight: FontWeight.w500,
        color: AppColors.ink(ctx),
        height: 1,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle card_title(BuildContext ctx) => _display(
        ctx,
        size: 22,
        height: 1.1,
        color: AppColors.card_dark_t1(ctx),
      );

  static TextStyle card_artist(BuildContext ctx) => _inter(
        ctx,
        size: 14,
        color: AppColors.card_dark_t2(ctx),
      );

  static TextStyle card_meta_label(BuildContext ctx) => _inter(
        ctx,
        size: 11,
        weight: FontWeight.w500,
        color: AppColors.card_dark_t3(ctx),
      );

  static TextStyle card_meta_value(BuildContext ctx) => _inter(
        ctx,
        size: 14,
        weight: FontWeight.w600,
        color: AppColors.card_dark_t1(ctx),
      );

  static TextStyle wordmark(BuildContext ctx) => _display(
        ctx,
        size: 22,
        height: 1,
      );

  static TextStyle button(BuildContext ctx) => _inter(
        ctx,
        size: 16,
        weight: FontWeight.w700,
        height: 1,
      );

  static TextStyle settings_title(BuildContext ctx) => _inter(
        ctx,
        size: 15,
        weight: FontWeight.w600,
        height: 1.3,
      );

  static TextStyle settings_sub(BuildContext ctx) => _inter(
        ctx,
        size: 12,
        height: 1.4,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle section_label(BuildContext ctx) => _inter(
        ctx,
        size: 11,
        weight: FontWeight.w700,
        color: AppColors.inkMuted(ctx),
        letterSpacing: 1.0,
        height: 1.3,
      );

  static TextStyle rec_match(BuildContext ctx) => _inter(
        ctx,
        size: 12,
        weight: FontWeight.w700,
        color: AppColors.accent(ctx),
        height: 1.2,
      );

  static TextStyle price(BuildContext ctx) => TextStyle(
        fontFamily: displayFamily,
        fontSize: 46,
        fontWeight: FontWeight.w500,
        color: AppColors.ink(ctx),
        height: 1.0,
      );

  static TextStyle price_note(BuildContext ctx) => _inter(
        ctx,
        size: 13,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle tab_label(BuildContext ctx, {required bool active}) => _inter(
        ctx,
        size: 11,
        weight: active ? FontWeight.w700 : FontWeight.w500,
        color: active ? AppColors.accent(ctx) : AppColors.inkMuted(ctx),
        height: 1.2,
      );

  static const TextStyle swipe_hint = TextStyle(
    fontFamily: textFamily,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    height: 1.0,
  );

  static const TextStyle priority_badge = TextStyle(
    fontFamily: textFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: Color(0xCCFFFFFF),
    height: 1.0,
  );

  static TextStyle oauth_url(BuildContext ctx) => _inter(
        ctx,
        size: 12,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle legal(BuildContext ctx) => _inter(
        ctx,
        size: 12,
        height: 1.5,
        color: AppColors.inkMuted(ctx),
      );

  static TextStyle numeric(
    BuildContext ctx, {
    double size = 24,
    FontWeight weight = FontWeight.w600,
  }) =>
      TextStyle(
        fontFamily: textFamily,
        fontSize: size,
        fontWeight: weight,
        color: AppColors.ink(ctx),
        height: 1.0,
        letterSpacing: -0.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
