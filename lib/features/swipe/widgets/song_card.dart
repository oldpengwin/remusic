import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/song_model.dart';

// The main song card — displayed in the swipe stack.
// Contains: album art, play overlay with ripple, song info, meta grid,
// loved badge (100+ plays), nostalgia badge, swipe hints.
// Dark card background regardless of app theme — matches prototype.

class SongCard extends StatefulWidget {
  final SongModel  song;
  final bool       is_playing;
  final VoidCallback on_play_tap;

  const SongCard({
    super.key,
    required this.song,
    required this.is_playing,
    required this.on_play_tap,
  });

  @override
  State<SongCard> createState() => _SongCardState();
}

class _SongCardState extends State<SongCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple_ctrl = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didUpdateWidget(SongCard old) {
    super.didUpdateWidget(old);
    if (widget.is_playing && !old.is_playing) {
      _ripple_ctrl.repeat();
    } else if (!widget.is_playing && old.is_playing) {
      _ripple_ctrl.stop();
      _ripple_ctrl.reset();
    }
  }

  @override
  void dispose() {
    _ripple_ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = _card_bg_for_index(widget.song.spotify_id);

    return Container(
      width:        double.infinity,
      constraints:  const BoxConstraints(maxWidth: AppDimensions.card_max_width),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(AppDimensions.card_border_r),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.35),
            blurRadius: 60,
            offset:     const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.card_border_r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Album art + overlays ────────────────────────────────────
            _AlbumArtSection(
              song:         widget.song,
              is_playing:   widget.is_playing,
              ripple_ctrl:  _ripple_ctrl,
              on_play_tap:  widget.on_play_tap,
              bg:           bg,
            ),

            // ── Song info ───────────────────────────────────────────────
            _SongInfoSection(song: widget.song),
          ],
        ),
      ),
    );
  }

  Color _card_bg_for_index(String spotify_id) {
    const colors = [
      Color(0xFF2D4A3E),
      Color(0xFF1A3040),
      Color(0xFF3D2B1F),
      Color(0xFF2A1A2E),
      Color(0xFF1F3420),
      Color(0xFF3A2810),
      Color(0xFF1C2D3A),
    ];
    final idx = spotify_id.codeUnits.fold(0, (a, b) => a + b) % colors.length;
    return colors[idx];
  }
}

// ── Album art section ─────────────────────────────────────────────────────────

class _AlbumArtSection extends StatelessWidget {
  final SongModel            song;
  final bool                 is_playing;
  final AnimationController  ripple_ctrl;
  final VoidCallback         on_play_tap;
  final Color                bg;

  const _AlbumArtSection({
    required this.song,
    required this.is_playing,
    required this.ripple_ctrl,
    required this.on_play_tap,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Album art
        AspectRatio(
          aspectRatio: 1,
          child: song.album_art_url != null
              ? CachedNetworkImage(
                  imageUrl: song.album_art_url!,
                  fit:      BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: bg,
                    child: Icon(Icons.music_note_rounded,
                        size: 80,
                        color: Colors.white.withOpacity(0.08)),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: bg,
                    child: Icon(Icons.music_note_rounded,
                        size: 80,
                        color: Colors.white.withOpacity(0.08)),
                  ),
                )
              : Container(
                  color: bg,
                  child: Icon(Icons.music_note_rounded,
                      size: 80,
                      color: Colors.white.withOpacity(0.08)),
                ),
        ),

        // Delete hint (left)
        Positioned(
          top:  14,
          left: 12,
          child: _SwipeHint(
            label: AppStrings.hint_delete,
            icon:  Icons.close_rounded,
            color: AppColors.delete_red(context),
          ),
        ),

        // Keep hint (right)
        Positioned(
          top:   14,
          right: 12,
          child: _SwipeHint(
            label: AppStrings.hint_keep,
            icon:  Icons.favorite_rounded,
            color: AppColors.keep_green(context),
          ),
        ),

        // Priority badge (top right, under hints)
        Positioned(
          top:   12,
          right: 12,
          child: _PriorityBadge(song: song),
        ),

        // Play overlay (centered)
        Positioned.fill(
          child: Center(
            child: _PlayOverlay(
              is_playing:  is_playing,
              ripple_ctrl: ripple_ctrl,
              on_tap:      on_play_tap,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Swipe hint ────────────────────────────────────────────────────────────────

class SwipeHintOverlay extends StatelessWidget {
  final double drag_x;

  const SwipeHintOverlay({super.key, required this.drag_x});

  @override
  Widget build(BuildContext context) {
    final delete_opacity = drag_x < -AppDimensions.swipe_hint_threshold
        ? ((-drag_x - AppDimensions.swipe_hint_threshold) / 70).clamp(0.0, 1.0)
        : 0.0;
    final keep_opacity = drag_x > AppDimensions.swipe_hint_threshold
        ? ((drag_x - AppDimensions.swipe_hint_threshold) / 70).clamp(0.0, 1.0)
        : 0.0;

    return Stack(
      children: [
        Positioned(
          top:  14,
          left: 12,
          child: Opacity(
            opacity: delete_opacity,
            child: _SwipeHint(
              label: AppStrings.hint_delete,
              icon:  Icons.close_rounded,
              color: AppColors.delete_red(context),
            ),
          ),
        ),
        Positioned(
          top:   14,
          right: 12,
          child: Opacity(
            opacity: keep_opacity,
            child: _SwipeHint(
              label: AppStrings.hint_keep,
              icon:  Icons.favorite_rounded,
              color: AppColors.keep_green(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _SwipeHint extends StatelessWidget {
  final String   label;
  final IconData icon;
  final Color    color;

  const _SwipeHint({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color:        color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.swipe_hint,
          ),
        ],
      ),
    );
  }
}

// ── Priority badge ────────────────────────────────────────────────────────────

class _PriorityBadge extends StatelessWidget {
  final SongModel song;
  const _PriorityBadge({required this.song});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color:        Colors.black.withOpacity(0.45),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${AppStrings.priority_label} ${song.priority_display}',
        style: AppTextStyles.priority_badge,
      ),
    );
  }
}

// ── Play overlay ──────────────────────────────────────────────────────────────

class _PlayOverlay extends StatelessWidget {
  final bool                is_playing;
  final AnimationController ripple_ctrl;
  final VoidCallback        on_tap;

  const _PlayOverlay({
    required this.is_playing,
    required this.ripple_ctrl,
    required this.on_tap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: on_tap,
      child: SizedBox(
        width:  64,
        height: 64,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ripple rings (only when playing)
            if (is_playing) ...[
              _RippleRing(ctrl: ripple_ctrl, delay: 0.0),
              _RippleRing(ctrl: ripple_ctrl, delay: 0.4),
            ],

            // Play/pause button
            Container(
              width:  64,
              height: 64,
              decoration: BoxDecoration(
                color:  Colors.black.withOpacity(0.55),
                shape:  BoxShape.circle,
              ),
              child: Icon(
                is_playing
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size:  26,
                color: const Color(0xFFC2C5AA),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RippleRing extends StatelessWidget {
  final AnimationController ctrl;
  final double              delay;

  const _RippleRing({required this.ctrl, required this.delay});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, __) {
        final t       = ((ctrl.value - delay) % 1.0).clamp(0.0, 1.0);
        final size    = 64.0 + t * 116.0;
        final opacity = (1.0 - t) * 0.55;
        return Container(
          width:  size,
          height: size,
          decoration: BoxDecoration(
            shape:  BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFC2C5AA).withOpacity(opacity),
              width: 2.5,
            ),
          ),
        );
      },
    );
  }
}

// ── Song info section ─────────────────────────────────────────────────────────

class _SongInfoSection extends StatelessWidget {
  final SongModel song;
  const _SongInfoSection({required this.song});

  @override
  Widget build(BuildContext context) {
    return Container(
      color:   AppColors.card_dark_bg(context),
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.card_padding_h,
        AppDimensions.card_padding_v,
        AppDimensions.card_padding_h,
        AppDimensions.card_padding_v,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            song.title,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    21,
              fontWeight:  FontWeight.w500,
              color:       AppColors.card_dark_t1(context),
              height:      1.2,
            ),
            maxLines:  1,
            overflow:  TextOverflow.ellipsis,
          ),

          const SizedBox(height: 3),

          // Artist
          Text(
            song.artist,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   14,
              color:      AppColors.card_dark_t2(context),
            ),
            maxLines:  1,
            overflow:  TextOverflow.ellipsis,
          ),

          const SizedBox(height: 14),

          // Meta grid
          _MetaGrid(song: song),

          // Loved badge
          if (song.is_loved) ...[
            const SizedBox(height: 10),
            _LovedBadge(song: song, context: context),
          ],

          // Nostalgia badge
          if (song.nostalgia_count > 0) ...[
            const SizedBox(height: 10),
            _NostalgiaBadge(song: song, context: context),
          ],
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
    return Row(
      children: [
        Expanded(child: _MetaCell(label: 'Play Count', value: '${song.play_count} plays', context: context)),
        Expanded(child: _MetaCell(label: 'Saved', value: '${song.days_saved} days ago', context: context)),
        Expanded(child: _MetaCell(label: 'Size', value: song.size_display, context: context)),
        Expanded(child: _MetaCell(label: 'Last Played', value: song.last_played_display, context: context)),
      ],
    );
  }
}

class _MetaCell extends StatelessWidget {
  final String label;
  final String value;
  final BuildContext context;

  const _MetaCell({
    required this.label,
    required this.value,
    required this.context,
  });

  @override
  Widget build(BuildContext ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   AppDimensions.meta_label_font,
              color:      AppColors.card_dark_t3(ctx),
            )),
        const SizedBox(height: 3),
        Text(value,
            style: TextStyle(
              fontFamily:  'Monomakh',
              fontSize:    AppDimensions.meta_value_font,
              fontWeight:  FontWeight.w500,
              color:       AppColors.card_dark_t2(ctx),
            ),
            maxLines:  1,
            overflow:  TextOverflow.ellipsis),
      ],
    );
  }
}

class _LovedBadge extends StatelessWidget {
  final SongModel    song;
  final BuildContext context;
  const _LovedBadge({required this.song, required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color:        AppColors.loved_bg(ctx),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.loved_border(ctx), width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.heart_broken_rounded,
              size: 14, color: AppColors.loved_fg(ctx)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'You used to love this — last listened ${song.last_played_display}',
              style: TextStyle(
                fontFamily: 'Monomakh',
                fontSize:   12,
                color:      AppColors.loved_fg(ctx),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NostalgiaBadge extends StatelessWidget {
  final SongModel    song;
  final BuildContext context;
  const _NostalgiaBadge({required this.song, required this.context});

  @override
  Widget build(BuildContext ctx) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color:        AppColors.nostalgia_bg(ctx),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_rounded,
              size: 14, color: AppColors.nostalgia_fg(ctx)),
          const SizedBox(width: 6),
          Text(
            'Kept ${song.nostalgia_count} times — '
            '${song.keeps_until_protected} more to protect',
            style: TextStyle(
              fontFamily: 'Monomakh',
              fontSize:   13,
              color:      AppColors.nostalgia_fg(ctx),
            ),
          ),
        ],
      ),
    );
  }
}

// Re-export for use in swipe_screen
class AppTextStyles {
  static const TextStyle swipe_hint = TextStyle(
    fontFamily: 'Monomakh',
    fontSize:   14,
    fontWeight: FontWeight.w500,
    color:      Colors.white,
    height:     1.0,
  );
  static const TextStyle priority_badge = TextStyle(
    fontFamily: 'Monomakh',
    fontSize:   11,
    color:      Color(0xCCC2C5AA),
    height:     1.0,
  );
}