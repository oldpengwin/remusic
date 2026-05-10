import 'dart:math' as math;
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
import 'payment_view_model.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final List<_ConfettiPiece> _confetti = [];
  bool _confetti_spawned = false;

  @override
  Widget build(BuildContext context) {
    final vm_state = ref.watch(payment_view_model_provider);

    // Navigate to swipe on successful purchase + spawn confetti
    ref.listen(payment_view_model_provider, (prev, next) {
      next.whenData((state) {
        if (state.is_premium && !(prev?.valueOrNull?.is_premium ?? false)) {
          _spawn_confetti();
          Future.delayed(const Duration(milliseconds: 2200), () {
            if (mounted) context.go(AppRoutes.swipe);
          });
        }
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.error!,
                style: const TextStyle(fontFamily: 'Monomakh'),
              ),
              backgroundColor: AppColors.delete_red(context),
              behavior:        SnackBarBehavior.floating,
            ),
          );
          ref.read(payment_view_model_provider.notifier).clear_error();
        }
      });
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const AnimatedBg(),

          SafeArea(
            child: vm_state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:   (e, _) => Center(
                child: Text(
                  'Error: $e',
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    color: AppColors.text1(context),
                  ),
                ),
              ),
              data: (state) => _PaymentContent(
                state: state,
                vm:    ref.read(payment_view_model_provider.notifier),
              ),
            ),
          ),

          // Confetti overlay
          if (_confetti_spawned)
            ..._confetti.map((p) => _ConfettiWidget(piece: p)),
        ],
      ),
    );
  }

  void _spawn_confetti() {
    if (_confetti_spawned) return;
    final rng    = math.Random();
    final colors = [
      AppColorsLight.dusty_olive,
      AppColorsLight.pastel_green,
      AppColorsLight.dry_sage,
      AppColorsLight.camel,
      AppColorsLight.khaki,
      AppColorsLight.accent_red,
    ];

    setState(() {
      _confetti_spawned = true;
      _confetti.addAll(List.generate(50, (_) => _ConfettiPiece(
        x:          rng.nextDouble(),
        delay_ms:   (rng.nextDouble() * 400).round(),
        color:      colors[rng.nextInt(colors.length)],
      )));
    });
  }
}

// ── Content ───────────────────────────────────────────────────────────────────

class _PaymentContent extends StatelessWidget {
  final PaymentState    state;
  final PaymentViewModel vm;

  const _PaymentContent({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screen_h_padding,
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),

          // Logo
          const Center(
            child: RemusicLogo(size: LogoSize.medium),
          ),

          const SizedBox(height: 14),

          // Achievement pill
          _AchievementPill(),

          const SizedBox(height: 8),

          // Title
          Text(
            AppStrings.payment_title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    26,
              fontWeight:  FontWeight.w500,
              color:       AppColors.text1(context),
              height:      1.3,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            AppStrings.payment_body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   15,
              color:      AppColors.text3(context),
            ),
          ),

          const SizedBox(height: 20),

          // Stats mini grid
          _StatsMiniGrid(state: state),

          const SizedBox(height: 16),

          // Upgrade box
          _UpgradeBox(state: state, vm: vm),

          const SizedBox(height: 12),

          // Maybe later
          RemusicButton(
            label:   AppStrings.payment_later,
            variant: ButtonVariant.ghost,
            on_tap:  () => context.go(AppRoutes.swipe),
          ),

          const SizedBox(height: 12),

          Text(
            AppStrings.payment_footer,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   12,
              color:      AppColors.text4(context),
            ),
          ),

          const SizedBox(height: AppDimensions.screen_v_padding),
        ],
      ),
    );
  }
}

// ── Achievement pill ──────────────────────────────────────────────────────────

class _AchievementPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color:        AppColors.keep_green(context),
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.emoji_events_rounded,
            size:  16,
            color: AppColors.upgrade_fg(context),
          ),
          const SizedBox(width: 8),
          Text(
            AppStrings.payment_achievement,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    14,
              color:       AppColors.upgrade_fg(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats mini grid ────────────────────────────────────────────────────────────

class _StatsMiniGrid extends StatelessWidget {
  final PaymentState state;
  const _StatsMiniGrid({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color:        AppColors.input_bg(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _MiniStat(
            icon:  Icons.delete_rounded,
            value: '${state.deleted_count}',
            label: AppStrings.payment_stats_deleted,
          ),
          _MiniStat(
            icon:  Icons.shield_rounded,
            value: '${state.protected_count}',
            label: AppStrings.payment_stats_protected,
          ),
          _MiniStat(
            icon:  Icons.star_rounded,
            value: '${state.cleaned_pct}%',
            label: AppStrings.payment_stats_cleaned,
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String   value;
  final String   label;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 22, color: AppColors.accent(context)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily:  'Monomakh',
            fontSize:    24,
            fontWeight:  FontWeight.w500,
            color:       AppColors.text1(context),
            height:      1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Monomakh',
            fontSize:   12,
            color:      AppColors.text4(context),
          ),
        ),
      ],
    );
  }
}

// ── Upgrade box ───────────────────────────────────────────────────────────────

class _UpgradeBox extends StatelessWidget {
  final PaymentState     state;
  final PaymentViewModel vm;

  const _UpgradeBox({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
    final features = [
      AppStrings.payment_feature_1,
      AppStrings.payment_feature_2,
      AppStrings.payment_feature_3,
      AppStrings.payment_feature_4,
    ];

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color:        AppColors.keep_green(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.payment_continue,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    20,
              fontWeight:  FontWeight.w500,
              color:       AppColors.upgrade_fg(context),
              height:      1.3,
            ),
          ),

          const SizedBox(height: 16),

          // Feature list
          ...features.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size:  16,
                  color: AppColors.upgrade_sub(context),
                ),
                const SizedBox(width: 10),
                Text(
                  f,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   15,
                    color:      AppColors.upgrade_fg(context),
                  ),
                ),
              ],
            ),
          )),

          const SizedBox(height: 6),

          // Price
          Center(
            child: Column(
              children: [
                Text(
                  state.price_string,
                  style: TextStyle(
                    fontFamily:  'Monomakh',
                    fontSize:    46,
                    fontWeight:  FontWeight.w500,
                    color:       AppColors.upgrade_fg(context),
                    height:      1.0,
                  ),
                ),
                Text(
                  AppStrings.payment_price_note,
                  style: TextStyle(
                    fontFamily: 'Monomakh',
                    fontSize:   14,
                    color:      AppColors.upgrade_sub(context),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Purchase CTA
          _PurchaseButton(state: state, vm: vm),

          const SizedBox(height: 10),

          // Restore
          Center(
            child: TextButton(
              onPressed: state.is_restoring ? null : vm.restore,
              child: Text(
                state.is_restoring
                    ? 'Restoring…'
                    : AppStrings.iap_restore_btn,
                style: TextStyle(
                  fontFamily:  'Monomakh',
                  fontSize:    13,
                  color:       AppColors.upgrade_fg(context).withOpacity(0.7),
                  decoration:  TextDecoration.underline,
                  decorationColor:
                      AppColors.upgrade_fg(context).withOpacity(0.7),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Legal
          Center(
            child: Text(
              AppStrings.iap_legal,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Monomakh',
                fontSize:   11,
                color:      AppColors.upgrade_fg(context).withOpacity(0.6),
                height:     1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseButton extends StatelessWidget {
  final PaymentState     state;
  final PaymentViewModel vm;

  const _PurchaseButton({required this.state, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  double.infinity,
      height: AppDimensions.btn_height,
      decoration: BoxDecoration(
        color:        AppColors.upgrade_fg(context),
        borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
      ),
      child: Material(
        color:        Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
        child: InkWell(
          onTap:        state.is_purchasing ? null : vm.purchase,
          borderRadius: BorderRadius.circular(AppDimensions.btn_border_r),
          splashColor:  AppColors.keep_green(context).withOpacity(0.2),
          child: Center(
            child: state.is_purchasing
                ? SizedBox(
                    width:  22,
                    height: 22,
                    child:  CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color:       AppColors.keep_green(context),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_open_rounded,
                        size:  18,
                        color: AppColors.keep_green(context),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppStrings.payment_cta,
                        style: TextStyle(
                          fontFamily:  'Monomakh',
                          fontSize:    AppDimensions.btn_font,
                          color:       AppColors.keep_green(context),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ── Confetti ──────────────────────────────────────────────────────────────────

class _ConfettiPiece {
  final double x;
  final int    delay_ms;
  final Color  color;

  const _ConfettiPiece({
    required this.x,
    required this.delay_ms,
    required this.color,
  });
}

class _ConfettiWidget extends StatefulWidget {
  final _ConfettiPiece piece;
  const _ConfettiWidget({required this.piece});

  @override
  State<_ConfettiWidget> createState() => _ConfettiWidgetState();
}

class _ConfettiWidgetState extends State<_ConfettiWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 2000),
  );

  late final Animation<double> _fall = Tween(begin: -0.05, end: 1.1)
      .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));

  late final Animation<double> _opacity = Tween(begin: 1.0, end: 0.0)
      .animate(CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.6, 1.0),
      ));

  late final Animation<double> _rotate = Tween(begin: 0.0, end: math.pi * 4)
      .animate(_ctrl);

  @override
  void initState() {
    super.initState();
    Future.delayed(
      Duration(milliseconds: widget.piece.delay_ms),
      () { if (mounted) _ctrl.forward(); },
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Positioned(
        left:   widget.piece.x * screen.width,
        top:    _fall.value * screen.height,
        child:  Opacity(
          opacity: _opacity.value,
          child:   Transform.rotate(
            angle: _rotate.value,
            child: Container(
              width:  8,
              height: 8,
              decoration: BoxDecoration(
                color:        widget.piece.color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}