import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_page.dart';
import '../../services/iap_service.dart';
import '../swipe/swipe_view_model.dart';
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
    return ReMusicPageScaffold(
      maxContentWidth: 760,
      child: Column(
        children: [
          ReMusicHeader(
            title: 'Settings',
            subtitle: 'Services, senses and your data.',
            onBack: () => context.pop(),
          ),
          Expanded(
            child: vm_state.when(
              loading: () => const _SettingsLoader(),
              error: (error, stack) => _SettingsError(
                onRetry: () =>
                    ref.read(settings_view_model_provider.notifier).refresh(),
              ),
              data: (state) => _SettingsContent(
                state: state,
                vm: ref.read(settings_view_model_provider.notifier),
                on_autoplay_changed: (value) {
                  final settings = ref.read(settings_view_model_provider.notifier);
                  settings.set_autoplay(value);
                  if (!ref.exists(swipe_view_model_provider)) return;
                  final swipe = ref.read(swipe_view_model_provider.notifier);
                  swipe.set_autoplay(value);
                  if (!value) unawaited(swipe.stop_preview());
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsLoader extends StatelessWidget {
  const _SettingsLoader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: MomentGlyph(
        moment: UiMoment.dotRing,
        size: 36,
        color: AppColors.accent(context),
        initialActive: true,
        loop: true,
        interactive: false,
      ),
    );
  }
}

class _SettingsError extends StatelessWidget {
  final VoidCallback onRetry;

  const _SettingsError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('We couldn’t read your settings.', style: AppTextStyles.h3(context)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'They are still saved on this device. Try again.',
              style: AppTextStyles.body_small(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            RemusicButton(
              label: 'Try again',
              variant: ButtonVariant.secondary,
              expand: false,
              onTap: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  final SettingsState state;
  final SettingsViewModel vm;
  final ValueChanged<bool> on_autoplay_changed;

  const _SettingsContent({
    required this.state,
    required this.vm,
    required this.on_autoplay_changed,
  });

  Future<void> _confirmDisconnect(
    BuildContext context,
    String service,
    Future<void> Function() disconnect,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Disconnect $service?'),
        content: Text(
          'Your songs stay on this device. You can reconnect $service '
          'from Settings or the Connect screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await disconnect();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SettingsSectionLabel(text: AppStrings.settings_section_services),
          SettingsGroup(
            rows: [
              SettingsActionRow(
                icon: Icons.queue_music_rounded,
                title: AppStrings.spotify_name,
                subtitle: state.spotify_connected
                    ? 'Connected to your saved songs'
                    : 'Not connected',
                action_label: state.spotify_connected
                    ? AppStrings.settings_disconnect
                    : AppStrings.settings_connect_action,
                on_tap: state.spotify_connected
                    ? () => _confirmDisconnect(
                          context,
                          'Spotify',
                          vm.disconnect_spotify,
                        )
                    : () => context.push(AppRoutes.connect),
                action_color: state.spotify_connected
                    ? AppColors.inkMuted(context)
                    : AppColors.accent(context),
              ),
              SettingsActionRow(
                icon: Icons.apple_rounded,
                title: AppStrings.apple_name,
                subtitle: state.apple_connected
                    ? 'Connected to MusicKit'
                    : 'Not connected',
                action_label: state.apple_connected
                    ? AppStrings.settings_disconnect
                    : AppStrings.settings_connect_action,
                on_tap: state.apple_connected
                    ? () => _confirmDisconnect(
                          context,
                          'Apple Music',
                          vm.disconnect_apple,
                        )
                    : () => context.push(AppRoutes.connect),
                action_color: state.apple_connected
                    ? AppColors.inkMuted(context)
                    : AppColors.accent(context),
              ),
              SettingsActionRow(
                icon: Icons.radio_rounded,
                title: AppStrings.lastfm_name,
                subtitle: state.lastfm_connected
                    ? (state.lastfm_username == null
                        ? 'Connected for discovery'
                        : 'Connected as @${state.lastfm_username}')
                    : 'Not connected',
                action_label: state.lastfm_connected
                    ? AppStrings.settings_disconnect
                    : AppStrings.settings_connect_action,
                on_tap: state.lastfm_connected
                    ? () => _confirmDisconnect(
                          context,
                          'Last.fm',
                          vm.disconnect_lastfm,
                        )
                    : () => context.push(AppRoutes.connect),
                action_color: state.lastfm_connected
                    ? AppColors.inkMuted(context)
                    : AppColors.accent(context),
              ),
            ],
          ),
          const SettingsSectionLabel(text: AppStrings.settings_section_app),
          SettingsGroup(
            rows: [
              SettingsToggleRow(
                icon: Icons.notifications_none_rounded,
                title: AppStrings.settings_notifications,
                subtitle: AppStrings.settings_notif_sub,
                value: state.notifications_on,
                on_changed: vm.set_notifications,
              ),
              SettingsToggleRow(
                icon: Icons.vibration_rounded,
                title: AppStrings.settings_vibration,
                subtitle: AppStrings.settings_vibration_sub,
                value: state.vibration_on,
                on_changed: vm.set_vibration,
              ),
              SettingsToggleRow(
                icon: Icons.graphic_eq_rounded,
                title: AppStrings.settings_autoplay,
                subtitle: AppStrings.settings_autoplay_sub,
                value: state.autoplay_on,
                on_changed: on_autoplay_changed,
              ),
              SettingsToggleRow(
                icon: Icons.wifi_off_rounded,
                title: AppStrings.settings_offline,
                subtitle: AppStrings.settings_offline_sub,
                value: state.offline_mode,
                on_changed: vm.set_offline_mode,
              ),
              SettingsToggleRow(
                icon: Icons.dark_mode_outlined,
                title: AppStrings.settings_dark,
                subtitle: AppStrings.settings_dark_sub,
                value: state.dark_mode,
                on_changed: vm.set_dark_mode,
              ),
            ],
          ),
          const SettingsSectionLabel(text: 'Your cleanse'),
          _CleansePanel(state: state, vm: vm),
          const SettingsSectionLabel(text: 'About'),
          SettingsGroup(
            rows: [
              SettingsActionRow(
                icon: Icons.privacy_tip_outlined,
                title: AppStrings.settings_privacy,
                subtitle: 'How ReMusic handles your data',
                action_label: 'Read',
                on_tap: () => context.push(AppRoutes.privacy),
              ),
              SettingsActionRow(
                icon: Icons.description_outlined,
                title: AppStrings.settings_terms,
                subtitle: 'Apple’s standard end-user licence',
                action_label: 'Open',
                on_tap: () => _openTerms(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: Text(
              '${AppStrings.app_name} v${AppStrings.app_version} · ${AppStrings.built_by}',
              style: AppTextStyles.body_small(context).copyWith(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openTerms(BuildContext context) async {
    final uri = Uri.parse(AppStrings.terms_url);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open ${AppStrings.terms_url}')),
      );
    }
  }
}

class _CleansePanel extends StatelessWidget {
  final SettingsState state;
  final SettingsViewModel vm;

  const _CleansePanel({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screen_h_padding),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MomentGlyph(
                moment: UiMoment.starTrace,
                size: 34,
                color: accent,
                active: state.is_premium,
                initialActive: state.is_premium,
                interactive: false,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.is_premium ? 'Unlimited cleanse' : 'Free cleanse',
                      style: AppTextStyles.h4(context),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.is_premium
                          ? 'All decisions are unlocked on this device.'
                          : '${state.total_decisions} of ${AppDimensions.free_tier_limit} free decisions used.',
                      style: AppTextStyles.body_small(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!state.is_premium) ...[
            const SizedBox(height: AppSpacing.md),
            RemusicButton(
              label: AppStrings.settings_upgrade_btn,
              leading_icon: Icons.lock_open_rounded,
              onTap: () => context.push(AppRoutes.payment),
            ),
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: TextButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Checking your purchases…')),
                  );
                  final result = await vm.restore_purchases();
                  if (!context.mounted) return;
                  messenger.hideCurrentSnackBar();
                  messenger.showSnackBar(
                    SnackBar(content: Text(result.message)),
                  );
                },
                child: const Text(AppStrings.iap_restore_btn),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
