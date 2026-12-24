import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/priority_formula.dart';
import '../../data/models/song_model.dart';
import '../../shared/widgets/artwork_image.dart';
import '../../shared/widgets/remusic_button.dart';
import '../../shared/widgets/remusic_logo.dart';
import '../../shared/widgets/remusic_responsive.dart';
import '../../shared/widgets/tab_bar_widget.dart';
import 'library_view_model.dart';

/// The Library home: a fast overview of what is saved, how old it is and what
/// is ready to review. Nothing runs an ambient animation here; the covers are
/// the visual, and the dock stays the only moving element while the page is
/// idle.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(library_view_model_provider);
    final state = view.valueOrNull;
    final refreshing = ref.watch(library_refreshing_provider) ||
        (view.isLoading && view.hasValue);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: AppContentWidth(
          maxWidth: 760,
          child: Column(
            children: [
              _LibraryHeader(
                available: state?.available,
                syncing: refreshing,
                onRefresh: () => ref
                    .read(library_view_model_provider.notifier)
                    .refresh(),
              ),
              Expanded(
                child: view.when(
                  skipLoadingOnRefresh: true,
                  loading: () => const _LibraryLoader(),
                  error: (_, __) => _LibraryError(
                    onRetry: () =>
                        ref.invalidate(library_view_model_provider),
                  ),
                  data: (state) => _LibraryBody(
                    state: state,
                    onRefresh: () => ref
                        .read(library_view_model_provider.notifier)
                        .refresh(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  final int? available;
  final bool syncing;
  final VoidCallback onRefresh;

  const _LibraryHeader({
    required this.available,
    required this.syncing,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = syncing
        ? 'Syncing your library…'
        : available == null
            ? 'Reading your library…'
            : available == 0
                ? 'Your library is ready when you are.'
                : '${_formatCount(available!)} songs, sorted for you';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.screen_h_padding,
        AppSpacing.xs,
        AppDimensions.screen_h_padding,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          const RemusicLogo(size: LogoSize.small),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Library', style: AppTextStyles.h2(context)),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body_small(context),
                ),
              ],
            ),
          ),
          RemusicIconButton(
            icon: Icons.sync_rounded,
            semantic_label: 'Refresh library',
            onTap: syncing ? null : onRefresh,
          ),
          const SizedBox(width: AppSpacing.xxs),
          RemusicIconButton(
            icon: Icons.settings_rounded,
            semantic_label: 'Open settings',
            filled: true,
            onTap: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
    );
  }
}

class _LibraryLoader extends StatelessWidget {
  const _LibraryLoader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: AppColors.accent(context),
      ),
    );
  }
}

class _LibraryError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LibraryError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_off_outlined,
              size: 42,
              color: AppColors.inkMuted(context),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('We couldn’t read your library.', style: AppTextStyles.h3(context)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your saved songs are still on this device. Try opening the page again.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body_small(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            RemusicButton(
              label: 'Try again',
              leading_icon: Icons.refresh_rounded,
              expand: false,
              onTap: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryBody extends StatelessWidget {
  final LibraryState state;
  final Future<void> Function() onRefresh;

  const _LibraryBody({
    required this.state,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom +
        kTabBarSpace +
        AppSpacing.lg;

    final children = <Widget>[];
    if (state.is_empty) {
      children.add(_EmptyLibrary(
        hasSource: state.has_source,
        onRefresh: onRefresh,
      ));
    } else {
      children.add(
        state.available > 0
            ? _TodayCard(state: state)
            : _CaughtUpCard(),
      );
      if (state.years.isNotEmpty) {
        children.add(const SizedBox(height: AppSpacing.xl));
        children.add(_YearsSection(years: state.years));
      }
      if (state.recently_added.isNotEmpty) {
        children.add(const SizedBox(height: AppSpacing.xl));
        children.add(_RecentlyAdded(songs: state.recently_added));
      }
      children.add(const SizedBox(height: AppSpacing.xl));
      children.add(_StatsGrid(state: state));
    }

    return RefreshIndicator(
      color: AppColors.accent(context),
      backgroundColor: AppColors.surface(context),
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppDimensions.screen_h_padding,
          AppSpacing.xxs,
          AppDimensions.screen_h_padding,
          bottomInset,
        ),
        children: children,
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  final LibraryState state;

  const _TodayCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Semantics(
      button: true,
      label: 'Review ${state.available} songs in Clear',
      child: Material(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(AppRoutes.swipe),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: AppColors.line(context)),
            ),
            child: Row(
              children: [
                _ArtworkCollage(
                  songs: state.today,
                  total: state.available,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today', style: AppTextStyles.h3(context)),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatCount(state.available)} songs ready',
                        style: AppTextStyles.label(context),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Never played, then forgotten.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body_small(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.accentBorder(context)),
                  ),
                  child: Icon(Icons.arrow_forward_rounded, color: accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArtworkCollage extends StatelessWidget {
  final List<SongModel> songs;
  final int total;

  const _ArtworkCollage({
    required this.songs,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _cover(context, 0),
              const SizedBox(width: 6),
              _cover(context, 1),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _cover(context, 2),
              const SizedBox(width: 6),
              _cover(context, 3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cover(BuildContext context, int index) {
    final song = index < songs.length ? songs[index] : null;
    final showMore = index == 3 && total > songs.length;
    return SizedBox(
      width: 44,
      height: 44,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (song != null)
              ArtworkImage(
                url: song.album_art_url,
                memCacheWidth: 140,
                memCacheHeight: 140,
                localArtworkSize: 140,
                fallback: AlbumPlaceholder(
                  seed: song.spotify_id,
                  iconSize: 18,
                ),
              )
            else
              const AlbumPlaceholder(iconSize: 18),
            if (showMore)
              ColoredBox(
                color: Colors.black.withValues(alpha: 0.58),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '+${_shortCount(total - songs.length)}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.textFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _YearsSection extends StatelessWidget {
  final List<({int year, int count})> years;

  const _YearsSection({required this.years});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: 'Years', trailing: 'By year saved'),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: years.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.xs),
            itemBuilder: (_, index) => _YearCard(
              year: years[index].year,
              count: years[index].count,
              index: index,
            ),
          ),
        ),
      ],
    );
  }
}

class _YearCard extends StatelessWidget {
  final int year;
  final int count;
  final int index;

  const _YearCard({
    required this.year,
    required this.count,
    required this.index,
  });

  static const _palettes = <List<Color>>[
    [Color(0xFFF3A8C3), Color(0xFFF7D4B0)],
    [Color(0xFFCBE98A), Color(0xFFB5E6A8)],
    [Color(0xFFAFC5FC), Color(0xFFC5B9FF)],
    [Color(0xFFA8E7C7), Color(0xFF9ADED2)],
    [Color(0xFFF4D36C), Color(0xFFF1B36E)],
    [Color(0xFFD7C4FF), Color(0xFFF0B9DF)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _palettes[index % _palettes.length];
    const ink = Color(0xFF101513);
    return Container(
      width: 140,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$year',
            style: AppTextStyles.h2(context).copyWith(
              color: ink,
              fontSize: 28,
              height: 1,
            ),
          ),
          Text(
            '${_formatCount(count)} songs',
            style: AppTextStyles.body_small(context).copyWith(
              color: ink.withValues(alpha: 0.68),
              fontSize: 11.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentlyAdded extends StatelessWidget {
  final List<SongModel> songs;

  const _RecentlyAdded({required this.songs});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: 'Recently added', trailing: 'Newest first'),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: songs.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (_, index) => _RecentTile(song: songs[index]),
          ),
        ),
      ],
    );
  }
}

class _RecentTile extends StatelessWidget {
  final SongModel song;

  const _RecentTile({required this.song});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 128,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: AspectRatio(
              aspectRatio: 1,
              child: ArtworkImage(
                url: song.album_art_url,
                memCacheWidth: 260,
                memCacheHeight: 260,
                localArtworkSize: 260,
                fallback: AlbumPlaceholder(
                  seed: song.spotify_id,
                  iconSize: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            song.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label(context),
          ),
          const SizedBox(height: 2),
          Text(
            song.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body_small(context),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final LibraryState state;

  const _StatsGrid({required this.state});

  @override
  Widget build(BuildContext context) {
    final items = <_Stat>[
      _Stat(
        label: 'In library',
        value: _formatCount(state.total - state.deleted),
        icon: Icons.library_music_rounded,
      ),
      _Stat(
        label: 'Never played',
        value: _formatCount(state.never_played),
        icon: Icons.hourglass_empty_rounded,
      ),
      _Stat(
        label: 'Cleared',
        value: _formatCount(state.deleted),
        icon: Icons.delete_outline_rounded,
      ),
      _Stat(
        label: 'Space freed',
        value: PriorityFormula.format_storage(state.storage_saved_mb),
        icon: Icons.cloud_done_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: 'Your numbers'),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 600 ? 4 : 2;
            final gap = AppSpacing.xs;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final item in items)
                  SizedBox(width: width, child: _StatTile(stat: item)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Stat {
  final String label;
  final String value;
  final IconData icon;

  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
  });
}

class _StatTile extends StatelessWidget {
  final _Stat stat;

  const _StatTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(stat.icon, size: 18, color: AppColors.accent(context)),
          const SizedBox(height: 10),
          Text(
            stat.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.numeric(context, size: 26, weight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body_small(context),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionHeader({
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: AppTextStyles.label_large(context)),
        if (trailing != null) ...[
          const Spacer(),
          Text(
            trailing!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body_small(context),
          ),
        ],
      ],
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  final bool hasSource;
  final Future<void> Function() onRefresh;

  const _EmptyLibrary({
    required this.hasSource,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.accentSoft(context),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.library_music_rounded, size: 32, color: accent),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Your library is waiting',
            textAlign: TextAlign.center,
            style: AppTextStyles.h3(context),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hasSource
                ? 'We haven’t found saved songs yet. Refresh, or connect another service.'
                : 'Connect Apple Music or Spotify and ReMusic will read your saved songs on this device.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body_small(context),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (hasSource)
            RemusicButton(
              label: 'Refresh library',
              leading_icon: Icons.refresh_rounded,
              onTap: () {
                onRefresh();
              },
            )
          else
            RemusicButton(
              label: 'Connect a service',
              leading_icon: Icons.link_rounded,
              onTap: () => context.push(AppRoutes.connect),
            ),
          if (hasSource) ...[
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => context.push(AppRoutes.connect),
              child: const Text('Choose another service'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CaughtUpCard extends StatelessWidget {
  const _CaughtUpCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line(context)),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 42, color: AppColors.positive(context)),
          const SizedBox(height: AppSpacing.md),
          Text('All caught up', style: AppTextStyles.h3(context)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Every saved song has been cleared or is on a break. Find something to keep.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body_small(context),
          ),
          const SizedBox(height: AppSpacing.lg),
          RemusicButton(
            label: 'Discover music',
            leading_icon: Icons.explore_rounded,
            onTap: () => context.go(AppRoutes.discover),
          ),
        ],
      ),
    );
  }
}

String _formatCount(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String _shortCount(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}K';
  }
  return '$value';
}
