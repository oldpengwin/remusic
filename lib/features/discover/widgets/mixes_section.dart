import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/history_mix_model.dart';
import '../../../shared/widgets/artwork_image.dart';
import 'mix_sheet.dart';

/// Generated playlists from the user's own history. These are ReMusic's answer
/// to a generic "library" shelf: a small set of living mixes that can be
/// reshuffled and played without copying another app's home layout.
class MixesSection extends StatelessWidget {
  final List<HistoryMix> mixes;
  final VoidCallback onShuffle;

  const MixesSection({
    super.key,
    required this.mixes,
    required this.onShuffle,
  });

  @override
  Widget build(BuildContext context) {
    if (mixes.isEmpty) return const SizedBox.shrink();
    final accent = AppColors.accent(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screen_h_padding,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mixes',
                        style: AppTextStyles.h3(context),
                      ),
                      Text(
                        'Generated from your listening history.',
                        style: AppTextStyles.body_small(context),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onShuffle,
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 17),
                  label: const Text('Reshuffle'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 266,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screen_h_padding,
              ),
              itemCount: mixes.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final mix = mixes[index];
                return _MixCard(mix: mix);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MixCard extends StatelessWidget {
  final HistoryMix mix;

  const _MixCard({required this.mix});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    final first = mix.songs.first;
    final surface = AppColors.surface(context);
    final line = AppColors.line(context);

    return SizedBox(
      width: 172,
      height: 254,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: line),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => showMixSheet(context, mix),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 144,
                      height: 140,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        child: ArtworkImage(
                          url: first.album_art_url,
                          title: first.title,
                          artist: first.artist,
                          memCacheWidth: 320,
                          memCacheHeight: 320,
                          fallback: AlbumPlaceholder(
                            seed: first.spotify_id,
                            iconSize: 34,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            mix.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.h4(context),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.play_circle_fill_rounded, size: 19, color: accent),
                      ],
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      height: 30,
                      child: Text(
                        mix.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body_small(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${mix.count} tracks',
                      style: AppTextStyles.card_meta_label(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
