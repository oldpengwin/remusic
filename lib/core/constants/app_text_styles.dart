import 'package:flutter/material.dart';
import 'app_colors.dart';

// All text styles use Monomakh and pull colour from AppColors context helper.
// Never hardcode a colour directly in a TextStyle — always use AppColors.xxx(ctx).
// This ensures dark/light mode switches correctly everywhere automatically.

class AppTextStyles {
  AppTextStyles._();

  // ── Headings ──────────────────────────────────────────────────────────────

  static TextStyle h1(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 36,
        fontWeight: FontWeight.w500,
        color: AppColors.text1(ctx),
        height: 1.2,
      );

  static TextStyle h2(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 26,
        fontWeight: FontWeight.w500,
        color: AppColors.text1(ctx),
        height: 1.3,
      );

  static TextStyle h3(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: AppColors.text2(ctx),
        height: 1.4,
      );

  static TextStyle h4(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.text2(ctx),
        height: 1.4,
      );

  // ── Body ──────────────────────────────────────────────────────────────────

  static TextStyle body_large(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 17,
        color: AppColors.text2(ctx),
        height: 1.6,
      );

  static TextStyle body(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 15,
        color: AppColors.text3(ctx),
        height: 1.6,
      );

  static TextStyle body_small(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 13,
        color: AppColors.text4(ctx),
        height: 1.5,
      );

  // ── Labels ────────────────────────────────────────────────────────────────

  static TextStyle label_large(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 18,
        color: AppColors.text1(ctx),
        height: 1.3,
      );

  static TextStyle label(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.text2(ctx),
        height: 1.3,
      );

  static TextStyle label_small(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        color: AppColors.text4(ctx),
        height: 1.3,
      );

  // ── Specialised ───────────────────────────────────────────────────────────

  // Counter numbers (decisions made, countdown, stats)
  static TextStyle counter(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 42,
        fontWeight: FontWeight.w500,
        color: AppColors.text1(ctx),
        height: 1.0,
      );

  static TextStyle counter_suffix(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 22,
        color: AppColors.text4(ctx),
        height: 1.0,
      );

  static TextStyle countdown_large(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 56,
        fontWeight: FontWeight.w500,
        color: AppColors.text1(ctx),
        height: 1.0,
      );

  // Song card — always uses card_dark palette
  static TextStyle card_title(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 21,
        fontWeight: FontWeight.w500,
        color: AppColors.card_dark_t1(ctx),
        height: 1.2,
      );

  static TextStyle card_artist(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 14,
        color: AppColors.card_dark_t2(ctx),
        height: 1.3,
      );

  static TextStyle card_meta_label(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        color: AppColors.card_dark_t3(ctx),
        height: 1.3,
      );

  static TextStyle card_meta_value(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.card_dark_t2(ctx),
        height: 1.3,
      );

  // App name / logo wordmark
  static TextStyle wordmark(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: AppColors.text1(ctx),
        height: 1.0,
      );

  // Button text
  static TextStyle button(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 18,
        color: AppColors.text1(ctx),
        height: 1.0,
      );

  // Settings row title
  static TextStyle settings_title(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.text2(ctx),
        height: 1.3,
      );

  static TextStyle settings_sub(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        color: AppColors.text4(ctx),
        height: 1.3,
      );

  // Section labels (uppercase, spaced)
  static TextStyle section_label(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.text4(ctx),
        letterSpacing: 0.08 * 12,
        height: 1.3,
      );

  // Recommendation match score
  static TextStyle rec_match(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.accent(ctx),
        height: 1.2,
      );

  // Price display
  static TextStyle price(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 46,
        fontWeight: FontWeight.w500,
        color: AppColors.upgrade_fg(ctx),
        height: 1.0,
      );

  static TextStyle price_note(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 14,
        color: AppColors.upgrade_sub(ctx),
        height: 1.3,
      );

  // Tab bar labels
  static TextStyle tab_label(BuildContext ctx, {required bool active}) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: active ? AppColors.tab_active(ctx) : AppColors.text4(ctx),
        height: 1.2,
      );

  // Swipe hint overlay text (Delete / Keep)
  static const TextStyle swipe_hint = TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Colors.white,
        height: 1.0,
      );

  // Priority badge on card
  static const TextStyle priority_badge = TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 11,
        color: Color(0xCCC2C5AA),
        height: 1.0,
      );

  // OAuth URL bar (monospace feel)
  static TextStyle oauth_url(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 12,
        color: AppColors.text4(ctx),
        height: 1.3,
      );

  // About / legal small text
  static TextStyle legal(BuildContext ctx) => TextStyle(
        fontFamily: 'Monomakh',
        fontSize: 11,
        color: AppColors.text4(ctx),
        height: 1.6,
      );
}