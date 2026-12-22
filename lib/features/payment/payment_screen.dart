import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import 'payment_view_model.dart';

class PaymentScreen extends ConsumerWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(payment_view_model_provider);
    final vm = ref.read(payment_view_model_provider.notifier);
    return ReMusicPageScaffold(
      maxContentWidth: 640,
      child: state.when(
        loading: () => const Center(child: _PayLoader()),
        error: (error, stack) => _PayError(
          onRetry: () => ref.invalidate(payment_view_model_provider),
        ),
        data: (data) => _PaymentContent(state: data, vm: vm),
      ),
    );
  }
}

class _PayLoader extends StatelessWidget {
  const _PayLoader();

  @override
  Widget build(BuildContext context) {
    return MomentGlyph(
      moment: UiMoment.dotRing,
      size: 38,
      color: AppColors.accent(context),
      initialActive: true,
      loop: true,
      interactive: false,
    );
  }
}

class _PayError extends StatelessWidget {
  final VoidCallback onRetry;

  const _PayError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('The shop is taking a moment.', style: AppTextStyles.h3(context)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your library is untouched. Try opening the unlock screen again.',
              textAlign: TextAlign.center,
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

class _PaymentContent extends StatelessWidget {
  final PaymentState state;
  final PaymentViewModel vm;

  const _PaymentContent({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.screen_h_padding,
          AppSpacing.md,
          AppDimensions.screen_h_padding,
          AppSpacing.xxl,
        ),
        child: state.is_premium
            ? const _SuccessView()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Unlock ReMusic',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.h2(context),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      RemusicIconButton(
                        icon: Icons.close_rounded,
                        semantic_label: 'Close',
                        filled: true,
                        onTap: () => _close(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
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
                              moment: UiMoment.orbitPair,
                              size: 64,
                              color: AppColors.accent(context),
                              initialActive: true,
                              loop: true,
                              interactive: false,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state.total_decisions == 0
                                        ? 'One payment. Yours forever.'
                                        : 'Keep the cleanse going.',
                                    style: AppTextStyles.h3(context),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    state.total_decisions == 0
                                        ? 'Unlock unlimited decisions and remove the ads around your ear baths.'
                                        : '${state.total_decisions} decisions so far. Continue without limits.',
                                    style: AppTextStyles.body_small(context),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            state.price_string,
                            style: AppTextStyles.price(context),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'One-time payment · no subscription · yours forever',
                          style: AppTextStyles.body_small(context),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const _Benefit(label: AppStrings.payment_feature_1),
                        const _Benefit(label: AppStrings.payment_feature_2),
                        const _Benefit(label: AppStrings.payment_feature_3),
                        const _Benefit(label: AppStrings.payment_feature_4),
                      ],
                    ),
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _ErrorBanner(message: state.error!),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  RemusicButton(
                    label: state.is_purchasing
                        ? 'Opening the App Store…'
                        : 'Unlock unlimited · ${state.price_string}',
                    leading_icon: Icons.lock_open_rounded,
                    loading: state.is_purchasing,
                    onTap: state.is_purchasing || state.is_restoring ? null : vm.purchase,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  RemusicButton(
                    label: AppStrings.iap_restore_btn,
                    variant: ButtonVariant.secondary,
                    loading: state.is_restoring,
                    onTap: state.is_purchasing || state.is_restoring ? null : vm.restore,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  RemusicButton(
                    label: 'Maybe later',
                    variant: ButtonVariant.ghost,
                    onTap: () => _close(context),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Text(
                      AppStrings.iap_legal,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body_small(context).copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.swipe);
    }
  }
}

class _Benefit extends StatelessWidget {
  final String label;

  const _Benefit({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          MomentGlyph(
            moment: UiMoment.checkbox,
            size: 22,
            color: AppColors.accent(context),
            initialActive: true,
            interactive: false,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label, style: AppTextStyles.body(context))),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.negative(context).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.negative(context).withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: AppColors.negative(context)),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body_small(context).copyWith(
                color: AppColors.negative(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MomentGlyph(
              moment: UiMoment.starTrace,
              size: 96,
              color: AppColors.accent(context),
              initialActive: true,
              interactive: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Unlimited cleanse is on.', style: AppTextStyles.h1(context), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No more interruptions around the ear bath. Your library stays on this device.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body(context),
            ),
            const SizedBox(height: AppSpacing.xl),
            RemusicButton(
              label: 'Back to Clear',
              leading_icon: Icons.auto_awesome_rounded,
              onTap: () => context.go(AppRoutes.swipe),
            ),
          ],
        ),
      ),
    );
  }
}
