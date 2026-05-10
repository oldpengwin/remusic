import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/animated_bg.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_button.dart';
import 'settings_view_model.dart';
import 'widgets/settings_row.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(settings_view_model_provider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm_state = ref.watch(settings_view_model_provider);

    // Listen for IAP restore empty — show snackbar
    ref.listen(settings_view_model_provider, (_, next) {
      next.whenData((_) {
        // Any IAP error is handled by IapService.on_purchase_error
        // wired up in open_iap() and restore_purchases()
      });
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),
          SafeArea(
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────────────
                _SettingsHeader(on_back: () => context.pop()),

                // ── Content ────────────────────────────────────────────────
                Expanded(
                  child: vm_state.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => Center(
                      child: Text(
                        'Error: $e',
                        style: TextStyle(
                          fontFamily: 'Monomakh',
                          color: AppColors.text1(context),
                        ),
                      ),
                    ),
                    data: (state) => _SettingsContent(
                      state: state,
                      vm:    ref.read(settings_view_model_provider.notifier),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _SettingsHeader extends StatelessWidget {
  final VoidCallback on_back;
  const _SettingsHeader({required this.on_back});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
        vertical:   12,
      ),
      child: Row(
        children: [
          RemusicIconButton(
            icon:            Icons.arrow_back_ios_new_rounded,
            on_tap:          on_back,
            semantics_label: 'Go back',
          ),
          const Spacer(),
          const RemusicLogo(size: LogoSize.small, show_wordmark: true),
          const Spacer(),
          const SizedBox(width: AppDimensions.icon_btn),
        ],
      ),
    );
  }
}

// ── Content ───────────────────────────────────────────────────────────────────

class _SettingsContent extends StatelessWidget {
  final SettingsState    state;
  final SettingsViewModel vm;

  const _SettingsContent({
    required this.state,
    required this.vm,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.settings_title,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    26,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.text1(context),
                  ),
                ),
                Text(
                  AppStrings.settings_sub,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   14,
                    color:      AppColors.text3(context),
                  ),
                ),
              ],
            ),
          ),

          // ── Connected services ──────────────────────────────────────────
          const SettingsSectionLabel(
            text: AppStrings.settings_section_services,
          ),

          SettingsGroup(
            rows: [
              SettingsActionRow(
                icon:         Icons.queue_music_rounded,
                title:        AppStrings.spotify_name,
                subtitle:     state.spotify_connected
                    ? AppStrings.connected_badge
                    : AppStrings.settings_not_connected,
                action_label: state.spotify_connected
                    ? AppStrings.settings_disconnect
                    : AppStrings.settings_connect_action,
                on_tap: state.spotify_connected
                    ? vm.disconnect_spotify
                    : () => context.push(AppRoutes.connect),
                action_color: state.spotify_connected
                    ? AppColors.text3(context)
                    : AppColors.accent(context),
              ),
              SettingsActionRow(
                icon:         Icons.apple_rounded,
                title:        AppStrings.apple_name,
                subtitle:     state.apple_connected
                    ? AppStrings.connected_badge
                    : AppStrings.settings_not_connected,
                action_label: state.apple_connected
                    ? AppStrings.settings_disconnect
                    : AppStrings.settings_connect_action,
                on_tap: state.apple_connected
                    ? vm.disconnect_apple
                    : () => context.push(AppRoutes.connect),
                action_color: state.apple_connected
                    ? AppColors.text3(context)
                    : AppColors.accent(context),
              ),
              SettingsActionRow(
                icon:         Icons.radio_rounded,
                title:        AppStrings.lastfm_name,
                subtitle:     state.lastfm_connected
                    ? AppStrings.connected_badge
                    : AppStrings.settings_not_connected,
                action_label: state.lastfm_connected
                    ? AppStrings.settings_disconnect
                    : AppStrings.settings_connect_action,
                on_tap: state.lastfm_connected
                    ? vm.disconnect_lastfm
                    : () => context.push(AppRoutes.connect),
                action_color: state.lastfm_connected
                    ? AppColors.text3(context)
                    : AppColors.accent(context),
              ),
            ],
          ),

          // ── App settings ────────────────────────────────────────────────
          const SettingsSectionLabel(
            text: AppStrings.settings_section_app,
          ),

          SettingsGroup(
            rows: [
              SettingsToggleRow(
                icon:       Icons.notifications_rounded,
                title:      AppStrings.settings_notifications,
                subtitle:   AppStrings.settings_notif_sub,
                value:      state.notifications_on,
                on_changed: (v) => vm.set_notifications(v),
              ),
              SettingsToggleRow(
                icon:       Icons.vibration_rounded,
                title:      AppStrings.settings_vibration,
                subtitle:   AppStrings.settings_vibration_sub,
                value:      state.vibration_on,
                on_changed: (v) => vm.set_vibration(v),
              ),
              SettingsToggleRow(
                icon:       Icons.play_arrow_rounded,
                title:      AppStrings.settings_autoplay,
                subtitle:   AppStrings.settings_autoplay_sub,
                value:      state.autoplay_on,
                on_changed: (v) => vm.set_autoplay(v),
              ),
              SettingsToggleRow(
                icon:       Icons.wifi_off_rounded,
                title:      AppStrings.settings_offline,
                subtitle:   AppStrings.settings_offline_sub,
                value:      state.offline_mode,
                on_changed: (v) => vm.set_offline_mode(v),
              ),
              SettingsToggleRow(
                icon:       Icons.dark_mode_rounded,
                title:      AppStrings.settings_dark,
                subtitle:   AppStrings.settings_dark_sub,
                value:      state.dark_mode,
                on_changed: (v) => vm.set_dark_mode(v),
              ),
            ],
          ),

          // ── Account ─────────────────────────────────────────────────────
          const SettingsSectionLabel(
            text: AppStrings.settings_section_account,
          ),

          _AccountCard(state: state, vm: vm),

          // ── About ────────────────────────────────────────────────────────
          _AboutSection(context: context),

          const SizedBox(height: AppDimensions.screen_v_padding),
        ],
      ),
    );
  }
}

// ── Account card ──────────────────────────────────────────────────────────────

class _AccountCard extends StatelessWidget {
  final SettingsState     state;
  final SettingsViewModel vm;

  const _AccountCard({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        AppColors.keep_green(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            state.is_premium
                ? AppStrings.stats_premium
                : AppStrings.stats_free,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   14,
              color:      AppColors.upgrade_fg(context).withOpacity(0.8),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            state.decisions_display,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    30,
              fontWeight:  FontWeight.w500,
              color:       AppColors.upgrade_fg(context),
              height:      1.0,
            ),
          ),

          const SizedBox(height: 14),

          if (!state.is_premium) ...[
            RemusicButton(
              label:   AppStrings.settings_upgrade_btn,
              variant: ButtonVariant.secondary,
              on_tap:  () => context.push(AppRoutes.payment),
            ),
            const SizedBox(height: 8),
            // Restore purchases — required by App Store guidelines
            TextButton(
              onPressed: vm.restore_purchases,
              child: Text(
                AppStrings.iap_restore_btn,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   13,
                  color:      AppColors.upgrade_fg(context).withOpacity(0.7),
                  decoration: TextDecoration.underline,
                  decorationColor:
                      AppColors.upgrade_fg(context).withOpacity(0.7),
                ),
              ),
            ),
          ] else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size:  18,
                  color: AppColors.upgrade_fg(context),
                ),
                const SizedBox(width: 8),
                Text(
                  'Premium — unlimited decisions',
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   14,
                    color:      AppColors.upgrade_fg(context),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── About section ─────────────────────────────────────────────────────────────

class _AboutSection extends StatelessWidget {
  final BuildContext context;
  const _AboutSection({required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(
            '${AppStrings.app_name} v${AppStrings.app_version}',
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(ctx),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.built_by,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.text4(ctx),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _AboutLink(
                label:  AppStrings.settings_privacy,
                on_tap: () => Navigator.of(ctx)
                    .pushNamed(AppRoutes.privacy),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '·',
                  style: TextStyle(
                    color: AppColors.text4(ctx),
                  ),
                ),
              ),
              _AboutLink(
                label:  AppStrings.settings_terms,
                on_tap: () {/* Open terms URL */},
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutLink extends StatelessWidget {
  final String       label;
  final VoidCallback on_tap;

  const _AboutLink({required this.label, required this.on_tap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: on_tap,
      child: Text(
        label,
        style: TextStyle(
          fontFamily:  'Monomakh',
          fontSize:    13,
          color:       AppColors.text4(context),
          decoration:  TextDecoration.underline,
          decorationColor: AppColors.text4(context),
        ),
      ),
    );
  }
}