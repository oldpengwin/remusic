// All values in logical pixels.
// No hardcoded sizes anywhere else in the codebase — always reference here.
// Layouts are fluid; these are caps and minimums, not fixed values.

class AppDimensions {
  AppDimensions._();

  // ── Touch targets (Apple HIG minimum 44pt) ────────────────────────────────
  static const double touch_min         = 44.0;
  static const double icon_btn          = 44.0;
  static const double action_btn        = 68.0;   // delete / keep circle
  static const double tab_icon          = 44.0;   // tab bar tap area

  // ── Cards ─────────────────────────────────────────────────────────────────
  static const double card_max_width    = 340.0;
  static const double card_border_r     = 24.0;
  static const double card_padding_h    = 20.0;
  static const double card_padding_v    = 18.0;

  // ── Buttons ───────────────────────────────────────────────────────────────
  static const double btn_height        = 56.0;
  static const double btn_border_r      = 16.0;
  static const double btn_font          = 18.0;

  // ── Layout ────────────────────────────────────────────────────────────────
  static const double screen_h_padding  = 24.0;
  static const double screen_v_padding  = 20.0;
  static const double section_gap       = 20.0;
  static const double item_gap          = 12.0;
  static const double small_gap         = 8.0;

  // ── Tab bar ───────────────────────────────────────────────────────────────
  static const double tab_bar_height    = 56.0;   // + safe area inset bottom

  // ── Logo ──────────────────────────────────────────────────────────────────
  static const double logo_large        = 88.0;
  static const double logo_medium       = 60.0;
  static const double logo_small        = 38.0;
  static const double logo_mini         = 30.0;

  static const double logo_border_r_large   = 22.0;
  static const double logo_border_r_medium  = 16.0;
  static const double logo_border_r_small   = 10.0;
  static const double logo_border_r_mini    = 8.0;

  // ── Settings rows ─────────────────────────────────────────────────────────
  static const double settings_row_min_h    = 56.0;
  static const double settings_icon_size    = 34.0;
  static const double settings_icon_border_r= 8.0;

  // ── Stats grid ────────────────────────────────────────────────────────────
  static const double stat_card_border_r    = 18.0;
  static const double stat_icon_size        = 26.0;
  static const double stat_num_font         = 30.0;

  // ── Song card meta grid ───────────────────────────────────────────────────
  static const double meta_label_font       = 12.0;
  static const double meta_value_font       = 15.0;

  // ── Swipe physics ─────────────────────────────────────────────────────────
  static const double swipe_threshold       = 100.0;  // px to trigger decision
  static const double swipe_hint_threshold  = 25.0;   // px before hint appears
  static const double swipe_exit_offset     = 420.0;  // px card flies to off-screen
  static const double swipe_rotation_factor = 0.07;   // radians per px drag

  // ── Cleanser ──────────────────────────────────────────────────────────────
  static const double cleanser_anim_size    = 120.0;
  static const double waveform_height       = 48.0;
  static const int    waveform_bar_count    = 20;
  static const double waveform_bar_width    = 4.0;
  static const double waveform_bar_gap      = 3.0;
  static const double waveform_bar_min_h    = 6.0;
  static const double waveform_bar_max_h    = 42.0;

  // ── Atlas canvas ──────────────────────────────────────────────────────────
  static const double atlas_canvas_height   = 180.0;
  static const double atlas_node_min        = 8.0;
  static const double atlas_node_max        = 16.0;
  static const double atlas_you_size        = 14.0;

  // ── Progress bar ──────────────────────────────────────────────────────────
  static const double progress_bar_h        = 5.0;
  static const double progress_bar_max_w    = 220.0;

  // ── Discover sliders ──────────────────────────────────────────────────────
  static const double slider_track_h        = 6.0;
  static const double slider_thumb          = 22.0;

  // ── Recommendation rows ───────────────────────────────────────────────────
  static const double rec_cover_size        = 56.0;
  static const double rec_cover_border_r    = 10.0;
  static const double rec_action_btn        = 44.0;

  // ── Toast ─────────────────────────────────────────────────────────────────
  static const double toast_border_r        = 12.0;
  static const double toast_bottom_offset   = 110.0;

  // ── Blur / backdrop ───────────────────────────────────────────────────────
  static const double blur_card             = 12.0;
  static const double blur_tab              = 20.0;
  static const double blur_overlay          = 4.0;
  static const double blur_icon_btn         = 8.0;

  // ── Timers ────────────────────────────────────────────────────────────────
  static const int    swipe_anim_ms         = 280;    // card fly-out duration
  static const int    minute_toast_ms       = 30000;  // still deciding toast
  static const int    cleanser_duration_s   = 60;     // ear bath length
  static const int    ad_skip_delay_s       = 5;      // seconds before ad skip
  static const int    songs_per_session     = 10;     // songs before cleanser
  static const int    nostalgia_protect_cap = 5;      // keeps before protected
  static const int    protect_duration_days = 30;     // protection length
  static const int    free_tier_limit       = 300;    // decisions before paywall
  static const int    max_songs_per_hour    = 100;    // fatigue warning threshold
}