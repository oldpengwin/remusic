import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/remote/lastfm_api_service.dart';
import '../../../data/secure/keychain_service.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';
import '../../../shared/widgets/remusic_button.dart';
import '../connect_view_model.dart';

/// Three-step Last.fm key setup. Kept inline so the connection card never
/// bounces the user out to another screen mid-flow.
class LastfmSetupFlow extends ConsumerStatefulWidget {
  final VoidCallback? on_done;

  /// Test seam: the production flow always starts at the API page step.
  final int initial_step;

  const LastfmSetupFlow({
    super.key,
    this.on_done,
    this.initial_step = 0,
  });

  @override
  ConsumerState<LastfmSetupFlow> createState() => _LastfmSetupFlowState();
}

class _LastfmSetupFlowState extends ConsumerState<LastfmSetupFlow> {
  late int _step;
  bool _saving = false;
  String _key_error = '';
  String _username_error = '';
  String _verification_message = '';
  bool _key_verified = false;
  String _verified_username = '';
  final _key_ctrl = TextEditingController();
  final _username_ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _step = widget.initial_step.clamp(0, 3);
  }

  @override
  void dispose() {
    _key_ctrl.dispose();
    _username_ctrl.dispose();
    super.dispose();
  }

  void _next_step(int step) => setState(() {
        _step = step;
        _key_error = '';
        _username_error = '';
        _verification_message = '';
        _key_verified = false;
      });

  Future<void> _verify_and_link() async {
    if (_saving) return;
    final key = _key_ctrl.text.trim();
    final username = _username_ctrl.text.trim();
    if (key.isEmpty) {
      setState(() => _key_error = AppStrings.lastfm_empty_key);
      return;
    }
    if (!KeychainService.validate_lastfm_key(key)) {
      setState(() => _key_error =
          'Last.fm API keys are 32 hex characters.');
      return;
    }
    if (username.isEmpty) {
      setState(() => _username_error = 'Enter your Last.fm username.');
      return;
    }

    setState(() {
      _saving = true;
      _key_error = '';
      _username_error = '';
      _verification_message = '';
      _key_verified = false;
    });
    final LastfmVerification result;
    try {
      result = await ref
          .read(connect_view_model_provider.notifier)
          .save_lastfm_connection(api_key: key, username: username);
    } catch (error, stack) {
      debugPrint('[lastfm] verification failed: ${error.runtimeType}\n$stack');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _key_error = 'Could not verify Last.fm. Check the connection and try again.';
        _verification_message =
            'Could not verify Last.fm. Check the connection and try again.';
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (result.valid && result.username != null) {
        _verified_username = result.username!;
        _verification_message = result.message;
      } else {
        _key_verified = result.key_valid;
        if (!result.key_valid) {
          _key_error = result.message;
        } else {
          _key_error = '';
        }
        if (result.key_valid && !result.username_valid) {
          _username_error = result.message;
        }
        _verification_message = result.key_valid
            ? 'API key valid. ${result.username_valid ? '' : result.message}'.trim()
            : result.message;
      }
    });
    if (!result.valid) return;
    debugPrint('[lastfm] verified username: $_verified_username');
    _next_step(3);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(AppStrings.lastfm_setup_title, style: AppTextStyles.label(context)),
              const Spacer(),
              Text('Step ${(_step + 1).clamp(1, 4)} of 4', style: AppTextStyles.label_small(context)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(AppStrings.lastfm_setup_body, style: AppTextStyles.body_small(context)),
          const SizedBox(height: AppSpacing.md),
          _buildStep(context),
        ],
      ),
    );
  }

  Widget _buildStep(BuildContext context) {
    switch (_step) {
      case 0:
        return _Step(
          number: '1',
          label: AppStrings.lastfm_step1_label,
          child: RemusicButton(
            label: AppStrings.lastfm_step1_btn,
            leading_icon: Icons.open_in_new_rounded,
            onTap: () async {
              final uri = Uri.parse(AppStrings.lastfm_api_url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              _next_step(1);
            },
          ),
        );
      case 1:
        return _Step(
          number: '2',
          label: AppStrings.lastfm_step2_label,
          child: RemusicButton(
            label: AppStrings.lastfm_step2_btn,
            leading_icon: Icons.arrow_forward_rounded,
            onTap: () => _next_step(2),
          ),
        );
      case 2:
        return _Step(
          number: '3',
          label: AppStrings.lastfm_step3_label,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _username_ctrl,
                autofocus: true,
                textInputAction: TextInputAction.next,
                style: AppTextStyles.body(context).copyWith(color: AppColors.ink(context)),
                decoration: InputDecoration(
                  labelText: 'Last.fm username',
                  hintText: 'e.g. your-lastfm-name',
                  errorText: _username_error.isNotEmpty ? _username_error : null,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _key_ctrl,
                textInputAction: TextInputAction.done,
                style: AppTextStyles.body(context).copyWith(color: AppColors.ink(context)),
                decoration: InputDecoration(
                  labelText: 'Last.fm API key',
                  hintText: AppStrings.lastfm_step3_hint,
                  errorText: _key_error.isNotEmpty ? _key_error : null,
                ),
                onSubmitted: (_) => _verify_and_link(),
              ),
              if (_verification_message.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _key_verified
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: _key_verified
                          ? AppColors.positive(context)
                          : AppColors.warning(context),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        _verification_message,
                        style: AppTextStyles.body_small(context).copyWith(
                          color: _key_verified
                              ? AppColors.positive(context)
                              : AppColors.warning(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              RemusicButton(
                label: AppStrings.lastfm_step3_btn,
                leading_icon: Icons.verified_rounded,
                loading: _saving,
                onTap: _saving ? null : _verify_and_link,
              ),
            ],
          ),
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MomentGlyph(
                  moment: UiMoment.checkbox,
                  size: 24,
                  color: AppColors.accent(context),
                  active: true,
                  initialActive: true,
                  interactive: false,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'API key valid. Username verified: @$_verified_username.\n'
                    '${AppStrings.lastfm_step4_done}',
                    style: AppTextStyles.body(context),
                  ),
                ),
              ],
            ),
            if (widget.on_done != null) ...[
              const SizedBox(height: AppSpacing.sm),
              RemusicButton(
                label: 'Done',
                leading_icon: Icons.arrow_forward_rounded,
                variant: ButtonVariant.ghost,
                onTap: widget.on_done!,
              ),
            ],
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _Step extends StatelessWidget {
  final String number;
  final String label;
  final Widget child;

  const _Step({
    required this.number,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accentSoft(context),
                shape: BoxShape.circle,
              ),
              child: Text(
                number,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent(context),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(label, style: AppTextStyles.body_small(context))),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}
