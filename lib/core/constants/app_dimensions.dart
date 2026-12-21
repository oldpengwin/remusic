// Legacy geometry names are kept so existing widgets compile while the revamp
// moves them onto AppSpacing / AppRadii. Values follow the new 4pt rhythm.

import '../utils/dormancy_formula.dart';

class AppDimensions {
  AppDimensions._();

  // Touch targets.
  static const double touch_min = 48.0;
  static const double icon_btn = 46.0;
  static const double action_btn = 72.0;
  static const double tab_icon = 46.0;

  // Cards.
  static const double card_max_width = 360.0;
  static const double card_border_r = 28.0;
  static const double card_padding_h = 20.0;
  static const double card_padding_v = 18.0;

  // Buttons.
  static const double btn_height = 56.0;
  static const double btn_border_r = 14.0;
  static const double btn_font = 16.0;

  // Layout.
  static const double screen_h_padding = 20.0;
  static const double screen_v_padding = 20.0;
  static const double section_gap = 28.0;
  static const double item_gap = 12.0;
  static const double small_gap = 8.0;

  // Tab bar.
  static const double tab_bar_height = 68.0;

  // Logo.
  static const double logo_large = 96.0;
  static const double logo_medium = 64.0;
  static const double logo_small = 40.0;
  static const double logo_mini = 32.0;

  static const double logo_border_r_large = 24.0;
  static const double logo_border_r_medium = 18.0;
  static const double logo_border_r_small = 12.0;
  static const double logo_border_r_mini = 10.0;

  // Settings rows.
  static const double settings_row_min_h = 62.0;
  static const double settings_icon_size = 36.0;
  static const double settings_icon_border_r = 10.0;

  // Stats grid.
  static const double stat_card_border_r = 20.0;
  static const double stat_icon_size = 26.0;
  static const double stat_num_font = 32.0;

  // Song card meta grid.
  static const double meta_label_font = 11.0;
  static const double meta_value_font = 14.0;

  // Swipe physics.
  static const double swipe_threshold = 104.0;
  static const double swipe_hint_threshold = 25.0;
  static const double swipe_exit_offset = 460.0;
  static const double swipe_rotation_factor = 0.055;

  // Cleanser.
  static const double cleanser_anim_size = 132.0;
  static const double waveform_height = 48.0;
  static const int waveform_bar_count = 20;
  static const double waveform_bar_width = 4.0;
  static const double waveform_bar_gap = 3.0;
  static const double waveform_bar_min_h = 6.0;
  static const double waveform_bar_max_h = 42.0;

  // Atlas canvas.
  static const double atlas_canvas_height = 236.0;
  static const double atlas_node_min = 8.0;
  static const double atlas_node_max = 18.0;
  static const double atlas_you_size = 16.0;

  // Progress bar.
  static const double progress_bar_h = 6.0;
  static const double progress_bar_max_w = 220.0;

  // Discover sliders.
  static const double slider_track_h = 4.0;
  static const double slider_thumb = 22.0;

  // Recommendation rows.
  static const double rec_cover_size = 60.0;
  static const double rec_cover_border_r = 12.0;
  static const double rec_action_btn = 46.0;

  // Toast.
  static const double toast_border_r = 14.0;
  static const double toast_bottom_offset = 104.0;

  // Blur / backdrop.
  static const double blur_card = 12.0;
  static const double blur_tab = 20.0;
  static const double blur_overlay = 4.0;
  static const double blur_icon_btn = 8.0;

  // Timers.
  static const int swipe_anim_ms = 280;
  static const int minute_toast_ms = 30000;
  static const int cleanser_duration_s = 60;
  static const int ad_skip_delay_s = 5;
  static const int songs_per_session = 10;
  static const int nostalgia_protect_cap = 5;
  static const int protect_duration_days = 30;
  static const int free_tier_limit = DormancyFormula.freeLimit;
  static const int max_songs_per_hour = 100;
}
