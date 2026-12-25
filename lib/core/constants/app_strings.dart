// All user-facing strings in one place.
// No hardcoded strings anywhere else in the codebase.
// Keeps copy editing, localisation prep, and App Store review text consistent.

class AppStrings {
  AppStrings._();

  // ── App identity ──────────────────────────────────────────────────────────
  static const String app_name        = 'ReMusic';
  static const String app_tagline     = 'Rejuvenate your music palette.';
  static const String app_subtitle    = 'Clean out the forgotten, rediscover what you love.';
  static const String app_version     = '1.0.0';
  static const String app_bundle_id   = 'com.remusic.music';
  static const String built_by        = 'Made with ♪ by remusic';
  static const String privacy_email   = 'remusicsupport@gmail.com';
  static const String privacy_url     = 'https://oldpengwin.github.io/remusic-privacy/';

  // ── Onboarding ────────────────────────────────────────────────────────────
  static const String onboard_perk_1  = 'Free for your first 300 decisions';
  static const String onboard_perk_2  = '£5.99 one-time for unlimited use';
  static const String onboard_perk_3  = 'All data stored locally on device';
  static const String onboard_cta     = 'Get Started';
  static const String onboard_footer  = 'Built for iOS & Android · By remusic';

  // ── Connect ───────────────────────────────────────────────────────────────
  static const String connect_title   = 'Connect Your Music';
  static const String connect_body    = 'Choose at least one service to get started';
  static const String connect_cta     = 'Continue to Library';

  static const String spotify_name    = 'Spotify';
  static const String spotify_sub     = 'Stream your library';
  static const String apple_name      = 'Apple Music';
  static const String apple_sub       = 'Access downloaded songs';
  static const String lastfm_name     = 'Last.fm';
  static const String lastfm_sub      = 'Optional — Enhanced discovery';
  static const String connected_badge = 'Connected';

  // Last.fm setup
  static const String lastfm_setup_title = 'Last.fm API Key Setup';
  static const String lastfm_setup_body  =
      'To avoid rate limiting (2,600 calls/day), you\'ll need your own free Last.fm API key.';
  static const String lastfm_step1_label = 'Go to last.fm/api/account/create';
  static const String lastfm_step1_btn   = 'Open Last.fm API Page';
  static const String lastfm_step2_label = 'Create an API account — app name: ReMusic';
  static const String lastfm_step2_btn   = 'Done, I have my key';
  static const String lastfm_step3_label = 'Enter your Last.fm username and API key';
  static const String lastfm_step3_hint  = 'e.g. a1b2c3d4e5f6…';
  static const String lastfm_step3_btn   = 'Verify & Link';
  static const String lastfm_step4_done  = 'Last.fm is linked. Rate limiting is handled automatically.';
  static const String lastfm_api_url     = 'https://www.last.fm/api/account/create';
  static const String lastfm_empty_key   = 'Key cannot be empty';

  // ── Swipe ─────────────────────────────────────────────────────────────────
  static const String decisions_label      = 'Decisions Made';
  static const String hint_delete          = 'Delete';
  static const String hint_keep            = 'Keep';
  static const String until_cleanser_fmt   = '{n} song{s} until ear bath';
  static const String still_deciding       = 'Still deciding? Take your time, but don\'t overthink it!';
  static const String deleted_toast_fmt    = '{title} added to cleaned by ReMusic';
  static const String fatigue_toast        = 'You\'ve reviewed 90 songs this hour — consider a short break';
  static const String loved_badge_fmt      = 'You used to love this — last listened {date}';
  static const String nostalgia_badge_fmt  = 'Kept {n} times — {left} more to protect';
  static const String priority_label       = 'Priority';

  // Playlists created in Spotify / Apple Music
  static const String playlist_cleaned    = 'cleaned by ReMusic';
  static const String playlist_found      = 'found using ReMusic';
  static const String playlist_cleaned_desc = 'Songs cleaned from my library using ReMusic — remusic.app';
  static const String playlist_found_desc  = 'Songs discovered using ReMusic — remusic.app';

  // ── Cleanser ──────────────────────────────────────────────────────────────
  static const String cleanser_title      = 'Time for an Ear Bath';
  static const String cleanser_body       =
      'Like smelling coffee grounds between perfumes — refresh your ears before continuing.';
  static const String cleanser_play_btn   = 'Play Ambient Cleanser (1 min)';
  static const String cleanser_play_sub   = 'Relaxing ambient noise to reset your listening experience';
  static const String cleanser_ad_btn     = 'Watch Ad to Skip Wait';
  static const String cleanser_playing    = 'Resetting your musical palette…';
  static const String cleanser_footer     =
      'This helps prevent decision fatigue and keeps your library cleaning effective';
  static const String cleanser_offline    =
      'Offline mode — ads unavailable. Full cleanser required.';
  static const String cleanser_or         = 'or';

  // ── Stats ─────────────────────────────────────────────────────────────────
  static const String stats_title         = 'Your Progress';
  static const String stats_free          = 'Free Tier';
  static const String stats_premium       = 'Premium Member';
  static const String stats_total         = 'Total Decisions';
  static const String stats_deleted       = 'Songs Deleted';
  static const String stats_protected     = 'Protected';
  static const String stats_cleaned       = 'Library Cleaned';
  static const String stats_storage       = 'Storage Saved';
  static const String stats_free_progress = 'Free Tier Progress';
  static const String stats_remaining_fmt = '{n} decisions remaining in free tier';
  static const String stats_ready         = 'Ready to upgrade!';
  static const String stats_continue      = 'Continue Cleaning';
  static const String stats_upgrade       = 'Upgrade to Premium';

  // Achievements
  static const String ach_century_name    = 'Century Club';
  static const String ach_century_desc    = 'Made 100 decisions';
  static const String ach_declutter_name  = 'Declutter Master';
  static const String ach_declutter_desc  = 'Deleted 50+ songs';
  static const String ach_fresh_name      = 'Fresh Start';
  static const String ach_fresh_desc      = 'Cleaned 50%+ of library';

  // ── Settings ──────────────────────────────────────────────────────────────
  static const String settings_title          = 'Settings';
  static const String settings_sub            = 'Customise your experience';
  static const String settings_section_services = 'Connected Services';
  static const String settings_section_app    = 'App Settings';
  static const String settings_section_account= 'Account';
  static const String settings_notifications  = 'Notifications';
  static const String settings_notif_sub      = 'Get reminded to clean';
  static const String settings_vibration      = 'Vibration Feedback';
  static const String settings_vibration_sub  = 'Haptic feedback on swipes';
  static const String settings_autoplay       = 'Auto-play';
  static const String settings_autoplay_sub   = 'Play the current song automatically';
  static const String settings_offline        = 'Offline fallback';
  static const String settings_offline_sub    = 'Use downloaded songs when there is no connection';
  static const String settings_dark           = 'Dark Mode';
  static const String settings_dark_sub       = 'Switch to dark palette';
  static const String settings_disconnect     = 'Disconnect';
  static const String settings_connect_action = 'Connect';
  static const String settings_not_connected  = 'Not connected';
  static const String settings_privacy        = 'Privacy Policy';
  static const String settings_terms          = 'Terms of Service';
  static const String terms_url =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const String settings_upgrade_btn    = 'Upgrade to Premium';
  static const String settings_decisions_fmt  = '{n} decisions';

  // ── Payment ───────────────────────────────────────────────────────────────
  static const String payment_achievement     = 'Achievement Unlocked!';
  static const String payment_title           = '300 Decisions Complete!';
  static const String payment_body            = 'Here\'s what you\'ve accomplished so far:';
  static const String payment_continue        = 'Continue Your Journey';
  static const String payment_feature_1       = 'Unlimited music decisions';
  static const String payment_feature_2       = 'No interruptions';
  static const String payment_feature_3       = 'All features unlocked';
  static const String payment_feature_4       = 'One-time payment, yours forever';
  static const String payment_price           = '£5.99';
  static const String payment_price_note      = 'One-time payment';
  static const String payment_cta             = 'Upgrade Now';
  static const String payment_later           = 'Maybe later';
  static const String payment_footer          =
      'Secure payment via Apple · No subscription. No hidden fees.';
  static const String payment_stats_deleted   = 'Deleted';
  static const String payment_stats_protected = 'Protected';
  static const String payment_stats_cleaned   = 'Cleaned';

  // IAP sheet
  static const String iap_title               = 'In-App Purchase';
  static const String iap_product_title       = 'ReMusic Unlimited';
  static const String iap_product_sub         = 'One-time purchase · No subscription';
  static const String iap_product_id          = 'com.remusic.music.unlimited';
  static const String iap_purchase_btn        = 'Purchase with Apple ID';
  static const String iap_restore_btn         = 'Restore Purchases';
  static const String iap_legal               =
      'Payment charged to your Apple ID. Subject to Apple\'s T&Cs.';
  static const String iap_maybe_later         = 'Maybe Later';
  static const String iap_no_restore          =
      'No previous purchases found for this Apple ID.';
  static const String iap_price               = '£5.99';

  // ── ATT ───────────────────────────────────────────────────────────────────
  static const String att_title    =
      'Allow "ReMusic" to track your activity?';
  static const String att_body     =
      'Your data will be used to deliver personalised ads during palette cleansers.';
  static const String att_footer   =
      'You can change this in iOS Settings → Privacy → Tracking.';
  static const String att_allow    = 'Allow Tracking';
  static const String att_deny     = 'Ask App Not to Track';

  // ── Discover ──────────────────────────────────────────────────────────────
  static const String discover_title        = 'Discover Music';
  static const String discover_body         =
      'Adjust sliders to find music that matches your mood';
  static const String taste_title           = 'Your Taste Profile';
  static const String taste_based_fmt       = 'Based on {n} songs you\'ve kept';
  static const String taste_happiness       = 'Happiness';
  static const String taste_energy          = 'Energy';
  static const String taste_danceability    = 'Danceability';
  static const String taste_acoustic        = 'Acoustic';
  static const String sliders_title         = 'Shape the search';
  static const String sliders_body          =
      'Adjust how much each feature matters in recommendations';
  static const String weight_happiness      = 'Happiness Weight';
  static const String weight_energy         = 'Energy Weight';
  static const String weight_danceability   = 'Danceability Weight';
  static const String weight_acoustic       = 'Acoustic Weight';
  static const String rec_title             = 'Recommended for You';
  static const String atlas_title           = 'Artist Connection Atlas';
  static const String atlas_body            =
      'Your taste vector mapped to acoustic space. Your position drifts as you listen.';
  static const String atlas_you            = 'You';
  static const String atlas_trail          = 'Trail';
  static const String atlas_artists        = 'Artists';
  static const String atlas_source_label   = 'Audio Features Source';
  static const String atlas_source_sub     = 'AcousticBrainz (offline) · Musicae API (online)';
  static const String atlas_status_online  = 'Online';
  static const String atlas_status_offline = 'Offline';
  static const String how_title            = 'How Discovery Works';
  static const String how_body             =
      'Your taste profile is built from songs you keep. Sliders adjust how much each feature matters. Higher weight = that feature drives recommendations more.';
  static const String source_lastfm        = 'Last.fm';
  static const String source_spotify       = 'Spotify';
  static const String playlist_found_note  = 'Will appear in found using ReMusic playlist';
  static const String tag_mood             = 'mood match';
  static const String tag_acoustic         = 'acoustic match';
  static const String tag_rhythm           = 'rhythm match';
  static const String tag_low_energy       = 'low energy match';

  // ── Privacy Policy ────────────────────────────────────────────────────────
  static const String privacy_title         = 'Privacy Policy';
  static const String privacy_updated       = 'Effective 22 December 2026';
  static const String privacy_data_title    = 'Data We Collect';
  static const String privacy_data_body     =
      'ReMusic stores all data locally on your device. We do not operate servers that collect your personal information. Song decisions, nostalgia counters, and taste vectors are stored in on-device SQLite and iOS Keychain only.';
  static const String privacy_music_title   = 'Music Service Data';
  static const String privacy_music_body    =
      'When you connect Spotify or Apple Music, we access your library metadata via their official APIs. OAuth tokens are stored securely in iOS Keychain.';
  static const String privacy_ads_title     = 'Analytics & Ads';
  static const String privacy_ads_body      =
      'Free ear baths may offer a rewarded ad served by Google AdMob. Google may collect device identifiers, approximate location, ad interactions and diagnostics under its own policy. If you allow tracking at the iOS ATT prompt, the advertising identifier may be used for measurement and personalisation; decline in iOS Settings → Privacy & Security → Tracking to limit it.';
  static const String privacy_lastfm_title  = 'Last.fm API Keys';
  static const String privacy_lastfm_body   =
      'Your Last.fm API key is stored exclusively in iOS Keychain using kSecClassGenericPassword. It is never transmitted to ReMusic servers.';
  static const String privacy_delete_title  = 'Deletion';
  static const String privacy_delete_body   =
      'Deleting the app removes the local database. iOS Keychain items such as service tokens and the premium entitlement may persist according to iOS behaviour; disconnect a service inside ReMusic before deleting to remove its credentials. There is no ReMusic account to delete.';
  static const String privacy_contact_title = 'Contact';
  static const String privacy_contact_body  = 'remusicsupport@gmail.com';

  // ── OAuth ─────────────────────────────────────────────────────────────────
  static const String oauth_permission       = 'wants permission to access your library';
  static const String oauth_requesting       = 'ReMusic is requesting access to:';
  static const String oauth_authorise        = 'Authorise';
  static const String oauth_cancel           = 'Cancel';

  // OAuth scopes displayed in modal
  static const List<String> oauth_scopes_spotify = [
    'user-library-read',
    'user-read-recently-played',
    'playlist-modify-public',
    'playlist-modify-private',
  ];
  static const List<String> oauth_scopes_apple = [
    'music.readonly',
    'music.library',
    'music.playback',
  ];
  static const List<String> oauth_scopes_lastfm = [
    'read library',
    'scrobble',
    'read recent tracks',
  ];

  // OAuth URLs shown in the modal address bar
  static const String oauth_url_spotify  = 'accounts.spotify.com/authorize';
  static const String oauth_url_apple    = 'appleid.apple.com/auth/authorize';
  static const String oauth_url_lastfm   = 'last.fm/api/auth';

  // ── Ad overlay ────────────────────────────────────────────────────────────
  static const String ad_label         = 'Advertisement · Closes in {n}s';
  static const String ad_skip_btn      = 'Skip Ad & Continue';
  static const String ad_placeholder   = 'Ad content loads here';
  static const String ad_sdk_note      = '(AdMob / Google Mobile Ads SDK)';

  // ── Tab bar ───────────────────────────────────────────────────────────────
  static const String tab_clear        = 'Clear';
  static const String tab_discover     = 'Discover';

  // ── Notifications ─────────────────────────────────────────────────────────
  static const String notif_channel_id   = 'remusic_reminders';
  static const String notif_channel_name = 'ReMusic Reminders';
  static const String notif_channel_desc = 'Periodic reminders to clean your library';
  static const String notif_title        = 'Ready to clean your library?';
  static const String notif_body         = 'You have unreviewed songs waiting. Tap to continue.';
}