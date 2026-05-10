import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/remusic_button.dart';
import '../connect_view_model.dart';

// Three-step guided Last.fm API key setup flow.
// Shown inline on the connect screen when Last.fm is tapped.
// Matches the prototype's step-by-step UI exactly.
//
// Step 0: Link to last.fm/api/account/create
// Step 1: Confirm they have their key
// Step 2: Paste and validate the key
// Step 3: Success confirmation

class LastfmSetupFlow extends ConsumerStatefulWidget {
  const LastfmSetupFlow({super.key});

  @override
  ConsumerState<LastfmSetupFlow> createState() => _LastfmSetupFlowState();
}

class _LastfmSetupFlowState extends ConsumerState<LastfmSetupFlow> {
  int    _step         = 0;
  bool   _saving       = false;
  String _key_error    = '';
  final  _key_ctrl     = TextEditingController();
  final  _key_focus    = FocusNode();

  @override
  void dispose() {
    _key_ctrl.dispose();
    _key_focus.dispose();
    super.dispose();
  }

  void _next_step(int step) => setState(() {
    _step      = step;
    _key_error = '';
  });

  Future<void> _save_key(WidgetRef ref) async {
    final key = _key_ctrl.text.trim();
    if (key.isEmpty) {
      setState(() => _key_error = AppStrings.lastfm_empty_key);
      return;
    }

    setState(() { _saving = true; _key_error = ''; });

    final vm      = ref.read(connect_view_model_provider.notifier);
    final success = await vm.save_lastfm_key(key);

    if (!mounted) return;
    setState(() => _saving = false);

    if (success) {
      _next_step(3);
    } else {
      setState(() => _key_error =
          'Invalid key format. Last.fm API keys are 32 hex characters.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        return AnimatedContainer(
          duration:   const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color:        AppColors.card_bg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.border(context),
              width: 0.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    Icon(
                      Icons.radio_rounded,
                      size:  16,
                      color: AppColors.text2(context),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppStrings.lastfm_setup_title,
                      style: TextStyle(
                        fontFamily:  'Monomakh',
                        fontSize:    15,
                        fontWeight:  FontWeight.w500,
                        color:       AppColors.text2(context),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  AppStrings.lastfm_setup_body,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   13,
                    color:      AppColors.text3(context),
                    height:     1.6,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Steps
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _build_step(context, ref),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _build_step(BuildContext context, WidgetRef ref) {
    switch (_step) {
      case 0:
        return _Step(
          number:  '1',
          label:   AppStrings.lastfm_step1_label,
          context: context,
          child: RemusicButton(
            label:        AppStrings.lastfm_step1_btn,
            leading_icon: Icons.open_in_new_rounded,
            on_tap: () async {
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
          number:  '2',
          label:   AppStrings.lastfm_step2_label,
          context: context,
          child: RemusicButton(
            label:        AppStrings.lastfm_step2_btn,
            leading_icon: Icons.arrow_forward_rounded,
            on_tap: () => _next_step(2),
          ),
        );

      case 2:
        return _Step(
          number:  '3',
          label:   AppStrings.lastfm_step3_label,
          context: context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller:  _key_ctrl,
                focusNode:   _key_focus,
                autofocus:   true,
                style: TextStyle(
                  fontFamily: 'Monomakh',
                  fontSize:   14,
                  color:      AppColors.text1(context),
                ),
                decoration: InputDecoration(
                  hintText: AppStrings.lastfm_step3_hint,
                  errorText: _key_error.isNotEmpty ? _key_error : null,
                ),
                onSubmitted: (_) => _save_key(ref),
              ),
              const SizedBox(height: 8),
              RemusicButton(
                label:        AppStrings.lastfm_step3_btn,
                leading_icon: Icons.check_circle_rounded,
                loading:      _saving,
                on_tap:       _saving ? null : () => _save_key(ref),
              ),
            ],
          ),
        );

      case 3:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                size:  20,
                color: AppColors.keep_green(context),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppStrings.lastfm_step4_done,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   14,
                    color:      AppColors.text2(context),
                  ),
                ),
              ),
            ],
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }
}

class _Step extends StatelessWidget {
  final String  number;
  final String  label;
  final Widget  child;
  final BuildContext context;

  const _Step({
    required this.number,
    required this.label,
    required this.child,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width:  22,
              height: 22,
              decoration: BoxDecoration(
                color:       AppColors.keep_green(ctx),
                shape:       BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  number,
                  style: const TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    11,
                    color:       Colors.white,
                    fontWeight:  FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily:  'Monomakh',
                  fontSize:    13,
                  fontWeight:  FontWeight.w500,
                  color:       AppColors.text2(ctx),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

// Theme-aware camel background helper used only here
extension _AppColorExt on AppColors {
  static Color camel_bg(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark
          ? AppColorsDark.input_bg
          : AppColorsLight.camel;
}