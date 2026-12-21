import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';
import '../../../shared/widgets/remusic_button.dart';
import '../connect_view_model.dart';

/// Three-step Last.fm key setup. Kept inline so the connection card never
/// bounces the user out to another screen mid-flow.
class LastfmSetupFlow extends ConsumerStatefulWidget {
  const LastfmSetupFlow({super.key});

  @override
  ConsumerState<LastfmSetupFlow> createState() => _LastfmSetupFlowState();
}

class _LastfmSetupFlowState extends ConsumerState<LastfmSetupFlow> {
  int _step = 0;
  bool _saving = false;
  String _key_error = '';
  final _key_ctrl = TextEditingController();

  @override
  void dispose() {
    _key_ctrl.dispose();
    super.dispose();
  }

  void _next_step(int step) => setState(() {
        _step = step;
        _key_error = '';
      });

  Future<void> _save_key() async {
    final key = _key_ctrl.text.trim();
    if (key.isEmpty) {
      setState(() => _key_error = AppStrings.lastfm_empty_key);
      return;
    }

    setState(() {
      _saving = true;
      _key_error = '';
    });
    final success = await ref
        .read(connect_view_model_provider.notifier)
        .save_lastfm_key(key);
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      _next_step(3);
    } else {
      setState(() => _key_error = 'Invalid key format. Last.fm keys are 32 hex characters.');
    }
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
                controller: _key_ctrl,
                autofocus: true,
                textInputAction: TextInputAction.done,
                style: AppTextStyles.body(context).copyWith(color: AppColors.ink(context)),
                decoration: InputDecoration(
                  hintText: AppStrings.lastfm_step3_hint,
                  errorText: _key_error.isNotEmpty ? _key_error : null,
                ),
                onSubmitted: (_) => _save_key(),
              ),
              const SizedBox(height: AppSpacing.sm),
              RemusicButton(
                label: AppStrings.lastfm_step3_btn,
                leading_icon: Icons.check_rounded,
                loading: _saving,
                onTap: _saving ? null : _save_key,
              ),
            ],
          ),
        );
      case 3:
        return Row(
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
                AppStrings.lastfm_step4_done,
                style: AppTextStyles.body(context),
              ),
            ),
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
