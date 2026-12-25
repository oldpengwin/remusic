import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/motion/ui_moment.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/models/history_mix_model.dart';
import '../../../data/models/song_model.dart';
import '../../../domain/services/audio_analysis_service.dart';
import '../../../shared/widgets/artwork_image.dart';
import '../../../shared/widgets/moments/moment_glyph.dart';
import '../../../shared/widgets/player_seek_bar.dart';
import '../../../shared/widgets/remusic_button.dart';

/// Opens a generated mix. The first track starts as the sheet appears and the
/// next one begins when the current track ends; tapping a row switches tracks.
Future<void> showMixSheet(BuildContext context, HistoryMix mix) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MixSheet(mix: mix),
  );
}

class MixSheet extends StatefulWidget {
  final HistoryMix mix;

  const MixSheet({super.key, required this.mix});

  @override
  State<MixSheet> createState() => _MixSheetState();
}

class _MixSheetState extends State<MixSheet> {
  StreamSubscription<String?>? _completed_sub;
  int? _playing_index;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _completed_sub =
        AudioAnalysisService.instance.playback_completed.listen(_onCompleted);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _playIndex(0);
    });
  }

  @override
  void dispose() {
    _request++;
    _completed_sub?.cancel();
    unawaited(AudioAnalysisService.instance.stop_preview());
    super.dispose();
  }

  void _onCompleted(String? key) {
    if (!mounted) return;
    final index = _playing_index;
    if (index == null) return;
    final current = widget.mix.songs[index];
    if (key != AudioAnalysisService.preview_key_for(current)) return;
    final next = index + 1;
    if (next < widget.mix.songs.length) {
      _playIndex(next);
    } else {
      setState(() => _playing_index = null);
    }
  }

  Future<void> _playIndex(int index) async {
    final request = ++_request;
    setState(() => _playing_index = index);
    final song = widget.mix.songs[index];
    final started = await AudioAnalysisService.instance.play_preview(song);
    if (!mounted || request != _request) return;
    if (!started) {
      setState(() => _playing_index = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('That track could not start. Try another one in this mix.'),
        ),
      );
    }
  }

  void _stop() {
    _request++;
    setState(() => _playing_index = null);
    unawaited(AudioAnalysisService.instance.stop_preview());
  }

  @override
  Widget build(BuildContext context) {
    final mix = widget.mix;
    final height = MediaQuery.sizeOf(context).height * 0.82;
    final accent = AppColors.accent(context);
    final playing = _playing_index != null;
    final first = mix.songs.first;

    return SizedBox(
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface(context),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
          border: Border.all(color: AppColors.line(context)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screen_h_padding,
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      child: SizedBox(
                        width: 74,
                        height: 74,
                        child: ArtworkImage(
                          url: first.album_art_url,
                          title: first.title,
                          artist: first.artist,
                          memCacheWidth: 240,
                          memCacheHeight: 240,
                          fallback: AlbumPlaceholder(
                            seed: first.spotify_id,
                            iconSize: 30,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mix.title, style: AppTextStyles.h2(context)),
                          const SizedBox(height: 2),
                          Text(
                            mix.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body_small(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${mix.count} tracks · generated from your library',
                            style: AppTextStyles.card_meta_label(context),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.inkMuted(context),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screen_h_padding,
                ),
                child: RemusicButton(
                  label: playing ? 'Stop mix' : 'Play this mix',
                  leading_icon: playing
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                  expand: true,
                  onTap: playing ? _stop : () => _playIndex(0),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screen_h_padding,
                  AppSpacing.sm,
                  AppDimensions.screen_h_padding,
                  0,
                ),
                child: PlayerSeekBar(
                  progress: AudioAnalysisService.instance.playback_progress,
                  fallbackDuration: Duration(
                    milliseconds:
                        (_playing_index != null
                                ? mix.songs[_playing_index!].duration_ms
                                : mix.songs.first.duration_ms) ??
                            0,
                  ),
                  onSeek: (position) => unawaited(
                    AudioAnalysisService.instance.seek_to(position),
                  ),
                  enabled: playing,
                  activeColor: accent,
                  trackColor: AppColors.line(context),
                  labelColor: AppColors.inkMuted(context),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.only(
                    left: AppDimensions.screen_h_padding,
                    right: AppDimensions.screen_h_padding,
                    bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                  ),
                  itemCount: mix.songs.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: AppColors.line(context),
                  ),
                  itemBuilder: (context, index) {
                    final song = mix.songs[index];
                    final active = _playing_index == index;
                    return _MixTrackRow(
                      song: song,
                      index: index,
                      active: active,
                      accent: accent,
                      onTap: () {
                        if (active) {
                          _stop();
                        } else {
                          _playIndex(index);
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MixTrackRow extends StatelessWidget {
  final SongModel song;
  final int index;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _MixTrackRow({
    required this.song,
    required this.index,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.accentSoft(context) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '${index + 1}',
                  style: AppTextStyles.card_meta_label(context).copyWith(
                    color: active ? accent : AppColors.inkMuted(context),
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: ArtworkImage(
                    url: song.album_art_url,
                    title: song.title,
                    artist: song.artist,
                    memCacheWidth: 160,
                    memCacheHeight: 160,
                    fallback: AlbumPlaceholder(
                      seed: song.spotify_id,
                      iconSize: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label(context).copyWith(
                        color: active ? accent : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${song.artist} · ${song.play_count == 0 ? 'never played' : '${song.play_count} plays'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body_small(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              MomentGlyph(
                moment: UiMoment.playPause,
                size: 34,
                color: active ? accent : AppColors.inkMuted(context),
                active: active,
                initialActive: active,
                interactive: false,
                semanticLabel: active ? 'Playing' : 'Play ${song.title}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
