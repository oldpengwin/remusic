import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/song_model.dart';
import '../../../domain/services/audio_analysis_service.dart';
import '../../../shared/widgets/artwork_image.dart';
import '../../../shared/widgets/player_seek_bar.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';
import '../../../shared/widgets/remusic_page.dart';
import '../../../shared/widgets/waveform_animation.dart';

/// The sleeve. Always the dark listening surface, even in paper day mode.
/// It fills a fixed 340×560 canvas supplied by the swipe stage so layouts never
/// overflow and the art stays a perfect square.
class SongCard extends StatelessWidget {
  final SongModel song;
  final bool is_playing;
  final VoidCallback on_play_tap;
  final double drag_x;
  final ValueListenable<PlaybackProgress>? playback;
  final ValueChanged<Duration>? on_seek;

  const SongCard({
    super.key,
    required this.song,
    required this.is_playing,
    required this.on_play_tap,
    this.drag_x = 0,
    this.playback,
    this.on_seek,
  });

  @override
  Widget build(BuildContext context) {
    final art = song.album_art_url;
    return Container(
      width: 340,
      height: 500,
      decoration: BoxDecoration(
        color: AppColors.card_dark_bg(context),
        borderRadius: BorderRadius.circular(AppDimensions.card_border_r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 56,
            offset: const Offset(0, 22),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ArtworkImage(
                  url: art,
                  title: song.title,
                  artist: song.artist,
                  memCacheWidth: 640,
                  memCacheHeight: 640,
                  fallback: AlbumPlaceholder(
                    seed: song.spotify_id,
                    iconSize: 96,
                    showOrbit: true,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.28),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.14),
                          AppColors.card_dark_bg(context),
                        ],
                        stops: const [0.0, 0.24, 0.70, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 14,
                  child: _PriorityPill(song: song),
                ),
                if (drag_x < -AppDimensions.swipe_hint_threshold)
                  Positioned(
                    left: 14,
                    top: 54,
                    child: Opacity(
                      opacity: ((-drag_x - AppDimensions.swipe_hint_threshold) / 80)
                          .clamp(0.0, 1.0),
                      child: _SwipeHint(
                        label: AppStrings.hint_delete,
                        icon: Icons.delete_outline_rounded,
                        color: AppColors.delete_red(context),
                      ),
                    ),
                  ),
                if (drag_x > AppDimensions.swipe_hint_threshold)
                  Positioned(
                    right: 14,
                    top: 54,
                    child: Opacity(
                      opacity: ((drag_x - AppDimensions.swipe_hint_threshold) / 80)
                          .clamp(0.0, 1.0),
                      child: _SwipeHint(
                        label: AppStrings.hint_keep,
                        icon: Icons.favorite_rounded,
                        color: AppColors.keep_green(context),
                      ),
                    ),
                  ),
                Center(
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: MomentGlyph(
                      moment: UiMoment.playPause,
                      size: 64,
                      color: const Color(0xFFF4F1E8),
                      active: is_playing,
                      initialActive: is_playing,
                      semanticLabel: is_playing ? 'Pause' : 'Play',
                      onTap: on_play_tap,
                    ),
                  ),
                ),
                // ReMusic's own listening cue: a compact, quiet wave on the
                // sleeve. It only moves while the sleeve's audio is playing.
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: playback == null ? 14 : 42,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: is_playing ? 0.95 : 0.32,
                      duration: AppMotion.fast,
                      curve: AppMotion.enter,
                      child: WaveformAnimation(
                        is_playing: is_playing,
                        height: 24,
                        bar_count: 15,
                        bar_width: 2.5,
                        bar_gap: 3,
                        bar_min_h: 3,
                        bar_max_h: 17,
                      ),
                    ),
                  ),
                ),
                if (playback != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 4,
                    child: PlayerSeekBar(
                      progress: playback!,
                      fallbackDuration: Duration(
                        milliseconds: song.duration_ms ?? 0,
                      ),
                      onSeek: on_seek ?? (_) {},
                      enabled: is_playing,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.card_padding_h,
              AppSpacing.xs,
              AppDimensions.card_padding_h,
              AppSpacing.xs,
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.card_title(context),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.card_artist(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        song.source_service == 'apple_music' ? 'Apple Music' : 'Spotify',
                        style: AppTextStyles.card_meta_label(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _MetaGrid(song: song),
                  const SizedBox(height: AppSpacing.xs),
                  _BadgeRow(song: song),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  final SongModel song;

  const _PriorityPill({required this.song});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.hourglass_bottom_rounded, size: 13, color: Color(0xFFF4F1E8)),
          const SizedBox(width: 5),
          Text(
            'Dormancy ${song.dormancy_index}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF4F1E8),
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _SwipeHint({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaGrid extends StatelessWidget {
  final SongModel song;

  const _MetaGrid({required this.song});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetaCell(
                label: 'PLAYS',
                value: '${song.play_count}',
              ),
            ),
            Expanded(
              child: _MetaCell(
                label: 'SAVED',
                value: '${song.days_saved} days ago',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MetaCell(
                label: 'LAST PLAYED',
                value: song.last_played_display,
              ),
            ),
            Expanded(
              child: _MetaCell(
                label: 'SIZE',
                value: song.size_display,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetaCell extends StatelessWidget {
  final String label;
  final String value;

  const _MetaCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.card_meta_label(context).copyWith(letterSpacing: 0.6),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.card_meta_value(context),
        ),
      ],
    );
  }
}

class _BadgeRow extends StatelessWidget {
  final SongModel song;

  const _BadgeRow({required this.song});

  @override
  Widget build(BuildContext context) {
    final badges = <Widget>[];
    if (song.is_protected) {
      badges.add(
        ReMusicPill(
          label: 'Protected · ${song.keeps_until_protected == 0 ? 'on a break' : '${song.protected_until != null ? _daysLeft(song.protected_until!) : 30} days'}',
          icon: Icons.shield_outlined,
          color: AppColors.positive(context),
        ),
      );
    } else if (song.nostalgia_count > 0) {
      badges.add(
        ReMusicPill(
          label: 'Kept ${song.nostalgia_count}× · ${song.keeps_until_protected} to protect',
          icon: Icons.shield_outlined,
          color: AppColors.keep_green(context),
        ),
      );
    }
    if (song.is_loved) {
      badges.add(
        ReMusicPill(
          label: 'You used to love this',
          icon: Icons.heart_broken_outlined,
          color: AppColors.delete_red(context),
        ),
      );
    }
    if (badges.isEmpty) {
      return Text(
        '${song.days_saved} days in your library · ${song.play_count} plays',
        style: AppTextStyles.card_meta_label(context),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < badges.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            badges[i],
          ],
        ],
      ),
    );
  }

  int _daysLeft(int until) {
    final diff = until - DateTime.now().millisecondsSinceEpoch;
    return (diff / Duration.millisecondsPerDay).ceil().clamp(0, 30);
  }
}

