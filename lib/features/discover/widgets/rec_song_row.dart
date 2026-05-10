import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../data/models/rec_song_model.dart';

// A single recommendation row in the Discover tab.
// Shows: album art placeholder, title + source badge, artist,
// match percentage, BPM + key, match tags, found-playlist note.
// Two action buttons: play preview + add to found playlist.

class RecSongRow extends StatelessWidget {
  final RecSongModel  rec;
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
    return Container(
      margin:  const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        AppColors.card_bg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Album art / icon
          _RecCover(rec: rec),

          const SizedBox(width: 14),

          // Info column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + source badge
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        rec.title,
                        style: TextStyle(
                          fontFamily:  'Monomakh',
                          fontSize:    15,
                          fontWeight:  FontWeight.w500,
                          color:       AppColors.text1(context),
                        ),
                        maxLines:  1,
                        overflow:  TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _SourceBadge(source: rec.source, context: context),
                  ],
                ),

                // Artist
                if (rec.artist != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    rec.artist!,
                    style: TextStyle(
                      fontFamily: 'Monomakh',
                      fontSize:   13,
                      color:      AppColors.text4(context),
                    ),
                    maxLines:  1,
                    overflow:  TextOverflow.ellipsis,
                  ),
                ],

                const SizedBox(height: 3),

                // Match score + BPM + key
                Row(
                  children: [
                    Text(
                      '${rec.match_pct}% match',
                      style: TextStyle(
                        fontFamily:  'Monomakh',
                        fontSize:    12,
                        fontWeight:  FontWeight.w500,
                        color:       AppColors.accent(context),
                      ),
                    ),
                    if (rec.bpm != null || rec.musical_key != null) ...[
                      Text(
                        '  ·  ${rec.bpm_display} · ${rec.key_display}',
                        style: TextStyle(
                          fontFamily: 'Monomakh',
                          fontSize:   10,
                          color:      AppColors.text4(context),
                        ),
                      ),
                    ],
                  ],
                ),

                // Match tags
                if (rec.tags.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: rec.tags.map((tag) => _TagChip(
                      label:       tag.label,
                      is_positive: tag.is_positive,
                      context:     context,
                    )).toList(),
                  ),
                ],

                // Found playlist note
                if (rec.adds_to_found_playlist) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.add_circle_outline_rounded,
                          size: 10, color: AppColors.text4(context)),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          AppStrings.playlist_found_note,
                          style: TextStyle(
                            fontFamily: 'Monomakh',
                            fontSize:   10,
                            color:      AppColors.text4(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Action buttons
          Column(
            children: [
              _RecActionBtn(
                icon:  Icons.play_arrow_rounded,
                color: AppColors.accent(context),
                fg:    AppColors.card_dark_t1(context),
                on_tap: on_play,
              ),
              const SizedBox(height: 8),
              _RecActionBtn(
                icon:  Icons.add_rounded,
                color: AppColors.input_bg(context),
                fg:    AppColors.text2(context),
                on_tap: on_add,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecCover extends StatelessWidget {
  final RecSongModel rec;
  const _RecCover({required this.rec});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  AppDimensions.rec_cover_size,
      height: AppDimensions.rec_cover_size,
      decoration: BoxDecoration(
        color:        AppColors.input_bg(context),
        borderRadius: BorderRadius.circular(AppDimensions.rec_cover_border_r),
      ),
      child: rec.album_art_url != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.rec_cover_border_r),
              child: CachedNetworkImage(
                imageUrl:    rec.album_art_url!,
                fit:         BoxFit.cover,
                placeholder: (_, __) => _icon_placeholder(context),
                errorWidget: (_, __, ___) => _icon_placeholder(context),
              ),
            )
          : _icon_placeholder(context),
    );
  }

  Widget _icon_placeholder(BuildContext context) => Center(
        child: Icon(
          Icons.music_note_rounded,
          size:  24,
          color: AppColors.text2(context),
        ),
      );
}

class _SourceBadge extends StatelessWidget {
  final RecSource    source;
  final BuildContext context;
  const _SourceBadge({required this.source, required this.context});

  @override
  Widget build(BuildContext ctx) {
    final is_lastfm = source == RecSource.lastfm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color:        is_lastfm
            ? AppColors.delete_red(ctx)
            : AppColors.keep_green(ctx),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        is_lastfm ? AppStrings.source_lastfm : AppStrings.source_spotify,
        style: const TextStyle(
          fontFamily:  'Monomakh',
          fontSize:    10,
          color:       Colors.white,
          fontWeight:  FontWeight.w500,
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String       label;
  final bool         is_positive;
  final BuildContext context;
  const _TagChip({
    required this.label,
    required this.is_positive,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: is_positive
            ? AppColors.achievement_bg(ctx)
            : AppColors.input_bg(ctx),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Monomakh',
          fontSize:   10,
          color:      is_positive
              ? AppColors.achievement_fg(ctx)
              : AppColors.text2(ctx),
        ),
      ),
    );
  }
}

class _RecActionBtn extends StatelessWidget {
  final IconData     icon;
  final Color        color;
  final Color        fg;
  final VoidCallback?on_tap;
  const _RecActionBtn({
    required this.icon,
    required this.color,
    required this.fg,
    this.on_tap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: on_tap,
      child: Container(
        width:  AppDimensions.rec_action_btn,
        height: AppDimensions.rec_action_btn,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, size: 17, color: fg),
      ),
    );
  }
}