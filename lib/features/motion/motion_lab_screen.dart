import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/motion/ui_moment.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/moments/moment_glyph.dart';
import '../../shared/widgets/remusic_page.dart';

/// A live catalogue of every interaction in the motion vocabulary. The lab is
/// reachable from Settings; it is both a design record and a test surface.
class MotionLabScreen extends StatefulWidget {
  const MotionLabScreen({super.key});

  @override
  State<MotionLabScreen> createState() => _MotionLabScreenState();
}

class _MotionLabScreenState extends State<MotionLabScreen> {
  bool _playAll = false;

  static bool _isAmbient(UiMoment moment) {
    switch (moment) {
      case UiMoment.orbitPair:
      case UiMoment.wireCube:
      case UiMoment.pendulum:
      case UiMoment.twistLines:
      case UiMoment.dotRing:
      case UiMoment.dotGrid:
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ReMusicPageScaffold(
      maxContentWidth: 1100,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ReMusicHeader(
              title: 'Motion lab',
              subtitle: '36 interactions. Every one has a job.',
              onBack: () => Navigator.of(context).maybePop(),
              trailing: ReMusicPill(
                label: '${uiMomentCatalog.length} / 36',
                icon: Icons.check_rounded,
                color: AppColors.accent(context),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface(context),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  border: Border.all(color: AppColors.line(context)),
                ),
                child: Row(
                  children: [
                    MomentGlyph(
                      moment: UiMoment.orbitPair,
                      size: 62,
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
                            'Small moments, real feedback.',
                            style: AppTextStyles.h4(context),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap any tile. The same vocabulary carries the swipe, the ear bath, the charts and the settings.',
                            style: AppTextStyles.body_small(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    MomentGlyph(
                      moment: UiMoment.switchToggle,
                      size: 46,
                      color: AppColors.accent(context),
                      active: _playAll,
                      initialActive: _playAll,
                      semanticLabel: 'Play all interactions',
                      onTap: () => setState(() => _playAll = !_playAll),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                final columns = width >= 920
                    ? 6
                    : (width > 620 ? 5 : (width > 460 ? 4 : 3));
                return SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 0.86,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final spec = uiMomentCatalog[index];
                      final ambient = _isAmbient(spec.moment);
                      final running = _playAll || ambient;
                      return Tooltip(
                        message: spec.description,
                        waitDuration: const Duration(milliseconds: 500),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface(context),
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                            border: Border.all(color: AppColors.line(context)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              MomentGlyph(
                                key: ValueKey('${spec.index}-$_playAll'),
                                moment: spec.moment,
                                size: 54,
                                color: AppColors.ink(context),
                                initialActive: running,
                                loop: running,
                                semanticLabel: '${spec.label} interaction',
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(
                                  spec.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.label_small(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: uiMomentCatalog.length,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
