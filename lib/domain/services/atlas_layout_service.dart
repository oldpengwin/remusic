import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../data/models/taste_vector_model.dart';
import '../../data/models/rec_song_model.dart';
import '../../data/models/song_model.dart';
import '../../data/local/acoustic_cache_dao.dart';
import '../../data/local/song_dao.dart';
import '../../core/utils/taste_vector_math.dart';

// Computes the layout for the Artist Connection Atlas canvas.
//
// The atlas is a 2D projection of audio feature space:
//   X axis = valence (happiness) — left = sad, right = happy
//   Y axis = energy (inverted)   — top = high energy, bottom = low energy
//
// Nodes represent artists from the user's library, built dynamically from
// the songs table grouped by artist with average audio features from the
// audio_features cache. Falls back to a minimal seed set only when the
// user's library has no cached features at all (first launch, no AB data).
//
// Node size = relative play count (8–16px range).
// Edges connect artists with cosine similarity > 0.7.
// User dot = current taste vector projected to 2D.
// Trail = last 8 user dot positions, fading in opacity.
//
// Slider warping:
//   Increasing a weight dimension pulls nodes with high values
//   in that dimension toward each other (compresses that axis).

class AtlasLayoutService {
  AtlasLayoutService._();
  static final AtlasLayoutService instance = AtlasLayoutService._();

  final SongDao         _song_dao  = SongDao();
  final AcousticCacheDao _cache_dao = AcousticCacheDao();

  // ── Dynamic artist data ───────────────────────────────────────────────────

  // Cached result so atlas doesn't re-query on every slider tick.
  // Invalidated on taste vector update (new keep decision).
  List<_ArtistData>? _artist_cache;
  DateTime?          _artist_cache_time;

  static const _cache_ttl = Duration(minutes: 5);

  /// Public entry point to pre-warm the artist cache in the background.
  /// Call on tab open — safe to call multiple times, TTL-gated internally.
  Future<void> warm_artist_cache() => _get_artists();

  /// Builds the artist dataset from the user's library.
  /// Groups songs by artist, joins with audio_features, averages the vectors.
  /// Returns at least 3 artists for a meaningful atlas — pads with
  /// the fallback seeds if fewer real artists have cached features.
  Future<List<_ArtistData>> _get_artists() async {
    // Return in-memory cache if fresh
    if (_artist_cache != null &&
        _artist_cache_time != null &&
        DateTime.now().difference(_artist_cache_time!) < _cache_ttl) {
      return _artist_cache!;
    }

    // Fetch all non-deleted songs from the library
    final all_songs = await _song_dao.fetch_swipe_stack();
    if (all_songs.isEmpty) {
      _artist_cache = _fallback_seeds;
      _artist_cache_time = DateTime.now();
      return _artist_cache!;
    }

    // Group by artist name (case-insensitive)
    final artist_songs = <String, List<SongModel>>{};
    for (final song in all_songs) {
      final key = song.artist.toLowerCase().trim();
      (artist_songs[key] ??= []).add(song);
    }

    // Fetch audio features for all distinct song IDs in one batch
    final all_ids = all_songs.map((s) => s.spotify_id).toList();
    final feature_map = await _cache_dao.fetch_many(all_ids);

    // Compute per-artist average feature vectors
    final artists = <_ArtistData>[];
    int color_idx = 0;

    for (final entry in artist_songs.entries) {
      final songs_with_features = entry.value
          .where((s) => feature_map.containsKey(s.spotify_id))
          .toList();

      if (songs_with_features.isEmpty) continue;

      // Average the 4 core dimensions across all songs by this artist
      double sum_v = 0, sum_e = 0, sum_d = 0, sum_a = 0;
      int    total_plays = 0;

      for (final s in songs_with_features) {
        final f = feature_map[s.spotify_id]!;
        sum_v += f.valence;
        sum_e += f.energy;
        sum_d += f.danceability;
        sum_a += f.acousticness;
        total_plays += s.play_count;
      }

      final n = songs_with_features.length.toDouble();
      artists.add(_ArtistData(
        // Display the original casing of the most-played song's artist name
        name:      entry.value
            .reduce((a, b) => a.play_count >= b.play_count ? a : b)
            .artist,
        valence:      (sum_v / n).clamp(0.0, 1.0),
        energy:       (sum_e / n).clamp(0.0, 1.0),
        danceability: (sum_d / n).clamp(0.0, 1.0),
        acousticness: (sum_a / n).clamp(0.0, 1.0),
        play_count: total_plays,
        color_idx:  color_idx++ % 7,
      ));
    }

    if (artists.isEmpty) {
      _artist_cache = _fallback_seeds;
      _artist_cache_time = DateTime.now();
      return _artist_cache!;
    }

    // Sort by play count descending — most-listened artists are larger nodes
    artists.sort((a, b) => b.play_count.compareTo(a.play_count));

    // Cap at 12 artists for readability on mobile
    final result = artists.take(12).toList();

    _artist_cache = result;
    _artist_cache_time = DateTime.now();
    return result;
  }

  /// Call after a keep decision so the next atlas render re-queries artists.
  void invalidate_artist_cache() {
    _artist_cache = null;
    _artist_cache_time = null;
  }

  // Fallback seeds for first launch or when library has no cached features.
  // These are generic placeholders — replaced by real data as soon as
  // the user's library has AcousticBrainz / Essentia coverage.
  static const List<_ArtistData> _fallback_seeds = [
    _ArtistData(name: 'Your Artists',   valence: 0.5, energy: 0.5, danceability: 0.5, acousticness: 0.5, play_count: 10, color_idx: 0),
    _ArtistData(name: 'Will Appear',    valence: 0.3, energy: 0.7, danceability: 0.4, acousticness: 0.3, play_count:  8, color_idx: 1),
    _ArtistData(name: 'As You Swipe',   valence: 0.7, energy: 0.4, danceability: 0.6, acousticness: 0.6, play_count:  6, color_idx: 2),
    _ArtistData(name: 'Keep Songs',     valence: 0.4, energy: 0.3, danceability: 0.3, acousticness: 0.8, play_count:  5, color_idx: 3),
    _ArtistData(name: 'To Build Atlas', valence: 0.6, energy: 0.6, danceability: 0.7, acousticness: 0.2, play_count:  4, color_idx: 4),
  ];

  // palette_size — one colour per slot
  static const int palette_size = 7;

  // ── Layout computation ────────────────────────────────────────────────────

  /// Computes the full atlas layout for painting.
  /// Called whenever slider weights change, taste vector updates, or
  /// dark mode toggles (colour change only).
  ///
  /// This is async because it queries SQLite on first call / cache miss.
  /// The canvas widget calls this in a FutureBuilder or via the provider.
  Future<AtlasLayout> compute_async({
    required TasteVectorModel      taste,
    required SliderWeights         weights,
    required List<AtlasTrailPoint> trail,
    required List<Color>           node_colors,
    required Size                  canvas_size,
  }) async {
    final artists = await _get_artists();
    return _build_layout(
      artists:     artists,
      taste:       taste,
      weights:     weights,
      trail:       trail,
      node_colors: node_colors,
      canvas_size: canvas_size,
    );
  }

  /// Synchronous version for AnimatedBuilder — uses cached artists only.
  /// Falls back to fallback seeds if no cache exists yet.
  AtlasLayout compute_sync({
    required TasteVectorModel      taste,
    required SliderWeights         weights,
    required List<AtlasTrailPoint> trail,
    required List<Color>           node_colors,
    required Size                  canvas_size,
  }) {
    return _build_layout(
      artists:     _artist_cache ?? _fallback_seeds,
      taste:       taste,
      weights:     weights,
      trail:       trail,
      node_colors: node_colors,
      canvas_size: canvas_size,
    );
  }

  AtlasLayout _build_layout({
    required List<_ArtistData>     artists,
    required TasteVectorModel      taste,
    required SliderWeights         weights,
    required List<AtlasTrailPoint> trail,
    required List<Color>           node_colors,
    required Size                  canvas_size,
  }) {
    final w_map = weights.as_map;

    // Max play count for node size normalisation
    final max_plays = artists.isEmpty
        ? 1
        : artists.map((a) => a.play_count).reduce(math.max);

    // Compute warped node positions
    final nodes = artists.map((artist) {
      final features = {
        'valence':      artist.valence,
        'energy':       artist.energy,
        'danceability': artist.danceability,
        'acousticness': artist.acousticness,
      };

      final (wx, wy) = TasteVectorMath.warp_atlas_node(
        base_x:  artist.valence,   // X axis = valence
        base_y:  artist.energy,    // Y axis = energy
        weights: w_map,
      );

      // Node size proportional to play count: 8–16px
      final size_pct = max_plays > 0
          ? (artist.play_count / max_plays).clamp(0.0, 1.0)
          : 0.5;
      final size = 8.0 + size_pct * 8.0;

      return AtlasNodeLayout(
        name:     artist.name,
        x:        wx * canvas_size.width,
        y:        wy * canvas_size.height,
        size:     size,
        color:    node_colors[artist.color_idx % node_colors.length],
        features: features,
      );
    }).toList();

    // Compute edges (cosine similarity > 0.7 between feature vectors)
    final edges = <AtlasEdge>[];
    for (int i = 0; i < nodes.length; i++) {
      for (int j = i + 1; j < nodes.length; j++) {
        final sim = TasteVectorMath.cosine_similarity(
          nodes[i].features,
          nodes[j].features,
        );
        if (sim > 0.7) {
          edges.add(AtlasEdge(
            from:    Offset(nodes[i].x, nodes[i].y),
            to:      Offset(nodes[j].x, nodes[j].y),
            opacity: ((sim - 0.7) / 0.3).clamp(0.1, 0.4),
          ));
        }
      }
    }

    // User dot position — project taste vector to 2D
    final (ux, uy) = taste.project_to_2d();
    final user_pos  = Offset(
      ux * canvas_size.width,
      uy * canvas_size.height,
    );

    // Trail: fading circles behind the user dot
    final trail_dots = trail.asMap().entries.map((entry) {
      final idx     = entry.key;
      final point   = entry.value;
      final opacity = 0.15 + (idx / math.max(trail.length, 1)) * 0.45;
      return AtlasTrailDot(
        position: Offset(
          point.x * canvas_size.width,
          point.y * canvas_size.height,
        ),
        opacity: opacity.clamp(0.15, 0.60),
        size:    5.0,
      );
    }).toList();

    return AtlasLayout(
      nodes:    nodes,
      edges:    edges,
      user_pos: user_pos,
      trail:    trail_dots,
    );
  }

  // ── Source indicator ──────────────────────────────────────────────────────

  AtlasSourceStatus source_status({required bool is_online}) =>
      is_online ? AtlasSourceStatus.online : AtlasSourceStatus.offline;
}

// ── Layout data classes ───────────────────────────────────────────────────────

class AtlasLayout {
  final List<AtlasNodeLayout> nodes;
  final List<AtlasEdge>       edges;
  final Offset                user_pos;
  final List<AtlasTrailDot>   trail;

  const AtlasLayout({
    required this.nodes,
    required this.edges,
    required this.user_pos,
    required this.trail,
  });
}

class AtlasNodeLayout {
  final String  name;
  final double  x;
  final double  y;
  final double  size;
  final Color   color;
  final Map<String, double> features;

  const AtlasNodeLayout({
    required this.name,
    required this.x,
    required this.y,
    required this.size,
    required this.color,
    required this.features,
  });

  Offset get offset => Offset(x, y);
  Rect   get tap_rect => Rect.fromCenter(
    center: offset,
    width:  math.max(size * 2, 44), // 44pt minimum tap target
    height: math.max(size * 2, 44),
  );
}

class AtlasEdge {
  final Offset from;
  final Offset to;
  final double opacity;
  const AtlasEdge({required this.from, required this.to, required this.opacity});
}

class AtlasTrailDot {
  final Offset position;
  final double opacity;
  final double size;
  const AtlasTrailDot({required this.position, required this.opacity, required this.size});
}

enum AtlasSourceStatus { online, offline }

// ── Internal artist data class ────────────────────────────────────────────────

class _ArtistData {
  final String name;
  final double valence;
  final double energy;
  final double danceability;
  final double acousticness;
  final int    play_count;
  final int    color_idx;

  const _ArtistData({
    required this.name,
    required this.valence,
    required this.energy,
    required this.danceability,
    required this.acousticness,
    required this.play_count,
    required this.color_idx,
  });
}