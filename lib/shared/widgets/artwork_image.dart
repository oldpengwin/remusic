import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/motion/ui_moment.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/remote/apple_music_service.dart';
import 'moments/moment_glyph.dart';

/// Album artwork from either a network URL or a local Apple Music reference.
///
/// Downloaded Apple Music tracks store `mpmedia://<persistentID>` because
/// MPMediaItem has no artwork URL. The native bridge resolves those bytes on
/// demand; network covers keep CachedNetworkImage's disk cache. Both paths
/// share the same static placeholder so a missing cover never renders an
/// empty, animating ornament.
class ArtworkImage extends StatelessWidget {
  final String? url;
  final String? title;
  final String? artist;
  final BoxFit fit;
  final Widget fallback;
  final Duration fadeInDuration;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final int localArtworkSize;

  const ArtworkImage({
    super.key,
    required this.url,
    required this.fallback,
    this.title,
    this.artist,
    this.fit = BoxFit.cover,
    this.fadeInDuration = AppMotion.standard,
    this.memCacheWidth,
    this.memCacheHeight,
    this.localArtworkSize = 600,
  });

  bool get _hasCatalogIdentity =>
      (title?.trim().isNotEmpty ?? false) ||
      (artist?.trim().isNotEmpty ?? false);

  Widget _catalogFallback() {
    if (!_hasCatalogIdentity) return fallback;
    return _LocalArtwork(
      id: '0',
      title: title,
      artist: artist,
      size: localArtworkSize,
      fit: fit,
      fallback: fallback,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = url;
    if (value == null || value.isEmpty) return _catalogFallback();

    if (value.startsWith('mpmedia://')) {
      return _LocalArtwork(
        id: value.substring('mpmedia://'.length),
        title: title,
        artist: artist,
        size: localArtworkSize,
        fit: fit,
        fallback: fallback,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
      );
    }

    return CachedNetworkImage(
      imageUrl: value,
      fit: fit,
      fadeInDuration: fadeInDuration,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) => _catalogFallback(),
    );
  }
}

class _LocalArtwork extends StatefulWidget {
  final String id;
  final String? title;
  final String? artist;
  final int size;
  final BoxFit fit;
  final Widget fallback;
  final int? memCacheWidth;
  final int? memCacheHeight;

  const _LocalArtwork({
    required this.id,
    required this.title,
    required this.artist,
    required this.size,
    required this.fit,
    required this.fallback,
    required this.memCacheWidth,
    required this.memCacheHeight,
  });

  @override
  State<_LocalArtwork> createState() => _LocalArtworkState();
}

class _LocalArtworkState extends State<_LocalArtwork> {
  late Future<Uint8List?> _artwork;

  @override
  void initState() {
    super.initState();
    _artwork = _mediaArtwork(
      widget.id,
      widget.size,
      title: widget.title,
      artist: widget.artist,
    );
  }

  @override
  void didUpdateWidget(covariant _LocalArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        oldWidget.size != widget.size ||
        oldWidget.title != widget.title ||
        oldWidget.artist != widget.artist) {
      _artwork = _mediaArtwork(
        widget.id,
        widget.size,
        title: widget.title,
        artist: widget.artist,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _artwork,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) return widget.fallback;
        return Image.memory(
          bytes,
          fit: widget.fit,
          cacheWidth: widget.memCacheWidth,
          cacheHeight: widget.memCacheHeight,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => widget.fallback,
        );
      },
    );
  }
}

/// A stable, static cover placeholder. The old fallback animated an orbit
/// behind every missing cover; that turned an empty image slot into a
/// full-time repaint. The seeded gradient still gives each album a distinct
/// neutral when no artwork can be resolved.
class AlbumPlaceholder extends StatelessWidget {
  final String seed;
  final double iconSize;
  final bool showOrbit;

  const AlbumPlaceholder({
    super.key,
    this.seed = '',
    this.iconSize = 64,
    this.showOrbit = false,
  });

  static const _palette = [
    Color(0xFF243A33),
    Color(0xFF2C3548),
    Color(0xFF3A2D29),
    Color(0xFF2D2A3B),
    Color(0xFF3B3526),
  ];

  @override
  Widget build(BuildContext context) {
    final hash = seed.codeUnits.fold<int>(0, (a, b) => a + b);
    final base = _palette[hash % _palette.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 1.1,
          colors: [
            Color.lerp(base, Colors.white, 0.16)!,
            base,
            const Color(0xFF141816),
          ],
        ),
      ),
      child: Center(
        child: showOrbit
            ? SizedBox(
                width: 220,
                height: 220,
                child: MomentGlyph(
                  moment: UiMoment.orbitPair,
                  size: 220,
                  color: Colors.white.withValues(alpha: 0.34),
                  initialActive: true,
                  loop: true,
                  duration: const Duration(seconds: 18),
                  interactive: false,
                ),
              )
            : Icon(
                Icons.album_rounded,
                size: iconSize,
                color: Colors.white.withValues(alpha: 0.16),
              ),
      ),
    );
  }
}

const int _maxArtworkFutures = 64;
final Map<String, Future<Uint8List?>> _artworkFutures = <String, Future<Uint8List?>>{};

Future<Uint8List?> _mediaArtwork(
  String id,
  int size, {
  String? title,
  String? artist,
}) {
  final key = '$id:$size:${title ?? ''}:${artist ?? ''}';
  final cached = _artworkFutures[key];
  if (cached != null) return cached;

  if (_artworkFutures.length >= _maxArtworkFutures) {
    _artworkFutures.remove(_artworkFutures.keys.first);
  }
  final future = AppleMusicService.instance.fetch_artwork(
    id,
    size: size,
    title: title,
    artist: artist,
  );
  _artworkFutures[key] = future;
  future.then((bytes) {
    if ((bytes == null || bytes.isEmpty) && identical(_artworkFutures[key], future)) {
      _artworkFutures.remove(key);
    }
  }, onError: (_) {
    if (identical(_artworkFutures[key], future)) {
      _artworkFutures.remove(key);
    }
  });
  return future;
}
