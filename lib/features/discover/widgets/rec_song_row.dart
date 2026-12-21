import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/rec_song_model.dart';

/// One discovery result: cover, match, why it matches, and the two actions
/// (preview and add to the public found playlist).
class RecSongRow extends StatelessWidget {
  final RecSongModel rec;
  final VoidCallback? on_play;
  final VoidCallback? on_add;

  const RecSongRow({
    super.key,
    required this.rec,
    this.on_play,
    this.on_add,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _Cover(rec: rec),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rec.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label(context),
                ),
                const SizedBox(height: 2),
                Text(
                  rec.artist ?? 'Unknown artist',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body_small(context),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft(context),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        '${rec.match_pct}% match',
                        style: AppTextStyles.label_small(context).copyWith(
                          color: accent,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    if (rec.bpm != null || rec.musical_key != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          '${rec.bpm_display} · ${rec.key_display}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body_small(context).copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                  ],
                ),
                if (rec.tags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: rec.tags
                        .take(3)
                        .map(
                          (tag) => Text(
                            tag.label,
                            style: AppTextStyles.label_small(context).copyWith(
                              fontSize: 10,
                              color: tag.is_positive
                                  ? AppColors.positive(context)
                                  : AppColors.inkMuted(context),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (rec.adds_to_found_playlist) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Adds to found using ReMusic',
                    style: AppTextStyles.body_small(context).copyWith(fontSize: 10.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Column(
            children: [
              _RoundAction(
                icon: Icons.play_arrow_rounded,
                semantic: 'Play preview of ${rec.title}',
                background: AppColors.accent(context),
                foreground: AppColors.accentOn(context),
                enabled: on_play != null,
                onTap: on_play,
              ),
              const SizedBox(height: AppSpacing.xs),
              _RoundAction(
                icon: Icons.add_rounded,
                semantic: 'Add ${rec.title} to found using ReMusic',
                background: AppColors.surfaceAlt(context),
                foreground: AppColors.ink(context),
                enabled: on_add != null,
                onTap: on_add,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final RecSongModel rec;

  const _Cover({required this.rec});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.rec_cover_border_r);
    final fallback = Container(
      color: AppColors.surfaceAlt(context),
      alignment: Alignment.center,
      child: Icon(
        Icons.album_rounded,
        color: AppColors.inkMuted(context),
        size: 26,
      ),
    );
    return SizedBox(
      width: AppDimensions.rec_cover_size,
      height: AppDimensions.rec_cover_size,
      child: ClipRRect(
        borderRadius: radius,
        child: rec.album_art_url == null
            ? fallback
            : CachedNetworkImage(
                imageUrl: rec.album_art_url!,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String semantic;
  final Color background;
  final Color foreground;
  final bool enabled;
  final VoidCallback? onTap;

  const _RoundAction({
    required this.icon,
    required this.semantic,
    required this.background,
    required this.foreground,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: semantic,
      child: SizedBox(
        width: AppTargets.minTouch,
        height: AppTargets.minTouch,
        child: Material(
          color: background,
          shape: const CircleBorder(),
          child: IconButton(
            onPressed: enabled ? onTap : null,
            icon: Icon(icon, size: 21, color: foreground),
            splashRadius: 22,
            padding: EdgeInsets.zero,
          ),
        ),
      ),
    );
  }
}
