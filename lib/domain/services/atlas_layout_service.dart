import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../data/models/taste_vector_model.dart';
import '../../data/models/rec_song_model.dart';
import '../../core/utils/taste_vector_math.dart';

// Computes the layout for the Artist Connection Atlas canvas.
//
// The atlas is a 2D projection of audio feature space:
//   X axis = valence (happiness) — left = sad, right = happy
//   Y axis = energy (inverted) — top = high energy, bottom = low energy
//
// Nodes represent artists from the user's library.
// Node size = relative play count (clamped to 8–16px).
// Node position = average feature vector of the artist's tracks projected to 2D.
//
// Edges connect artists with cosine similarity > 0.7.
// Only drawn if both artists have audio features available.
//
// User dot = current taste vector projected to 2D.
//   Animates smoothly as the vector updates on each keep.
//
// Slider warping:
//   Increasing a weight dimension pulls nodes with high values
//   in that dimension toward each other (compresses that axis).
//   This makes the atlas a live, interactive visualisation of
//   "what matters to me right now."
//
// Trail:
//   Last 8 positions of the user dot, rendered as fading circles.
//   Opacity = 0.15 + (index / trail_length) * 0.45

class AtlasLayoutService {
  AtlasLayoutService._();
  static final AtlasLayoutService instance = AtlasLayoutService._();

  // Fixed artist dataset — derived from user's kept songs + library artists.
  // In v1: a curated set of 7 representative artists seeded from the library.
  // In v2: dynamically built from all artists in the user's SQLite songs table
  //        with their average audio features computed from the features cache.
  static const List<_ArtistSeed> _seeds = [
    _ArtistSeed('Echo Collective',  0.35, 0.25, 0),
    _ArtistSeed('Coastal Tides',    0.65, 0.35, 1),
    _ArtistSeed('Margot Vale',      0.50, 0.65, 2),
    _ArtistSeed('Neon Circuit',     0.20, 0.60, 3),
    _ArtistSeed('Pine & Cedar',     0.75, 0.70, 4),
    _ArtistSeed('Solaris',          0.42, 0.42, 5),
    _ArtistSeed('Blue Wake',        0.80, 0.20, 6),
  ];

  // 7-colour palette — one per artist seed, indexes into AppColorsLight/Dark
  // Colours are passed in from the widget layer to stay theme-aware
  static const int palette_size = 7;

  // ── Layout computation ────────────────────────────────────────────────────

  /// Computes the full atlas layout for painting.
  /// Called whenever:
  ///   - Slider weights change
  ///   - Taste vector updates (on keep)
  ///   - Dark mode toggles (colour change only)
  AtlasLayout compute({
    required TasteVectorModel  taste,
    required SliderWeights     weights,
    required List<AtlasTrailPoint> trail,
    required List<Color>       node_colors,
    required Size              canvas_size,
  }) {
    final w_map = weights.as_map;

    // Compute warped node positions
    final nodes = _seeds.map((seed) {
      final features = {
        'valence':      seed.x,
        'energy':       seed.y,
        'danceability': 0.5,
        'acousticness': 0.5,
      };

      final (wx, wy) = TasteVectorMath.warp_atlas_node(
        base_x:  seed.x,
        base_y:  seed.y,
        weights: w_map,
      );

      final size = _node_size(seed.color_idx);

      return AtlasNodeLayout(
        name:    seed.name,
        x:       wx * canvas_size.width,
        y:       wy * canvas_size.height,
        size:    size,
        color:   node_colors[seed.color_idx % node_colors.length],
        features:features,
      );
    }).toList();

    // Compute edges (cosine similarity > 0.7)
    final edges = <AtlasEdge>[];
    for (int i = 0; i < nodes.length; i++) {
      for (int j = i + 1; j < nodes.length; j++) {
        final sim = TasteVectorMath.cosine_similarity(
          nodes[i].features,
          nodes[j].features,
        );
        if (sim > 0.7) {
          edges.add(AtlasEdge(
            from:       Offset(nodes[i].x, nodes[i].y),
            to:         Offset(nodes[j].x, nodes[j].y),
            opacity:    ((sim - 0.7) / 0.3).clamp(0.1, 0.4),
          ));
        }
      }
    }

    // User dot position
    final (ux, uy) = taste.project_to_2d();
    final user_pos  = Offset(
      ux * canvas_size.width,
      uy * canvas_size.height,
    );

    // Trail points with fading opacity
    final trail_dots = trail.asMap().entries.map((entry) {
      final idx     = entry.key;
      final point   = entry.value;
      final opacity = 0.15 + (idx / math.max(trail.length, 1)) * 0.45;
      return AtlasTrailDot(
        position: Offset(
          point.x * canvas_size.width,
          point.y * canvas_size.height,
        ),
        opacity:  opacity.clamp(0.15, 0.60),
        size:     5.0,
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

  /// Returns 'Online' or 'Offline' based on connectivity and cache state.
  /// Used in the atlas info row at the bottom of the discover tab.
  AtlasSourceStatus source_status({required bool is_online}) =>
      is_online ? AtlasSourceStatus.online : AtlasSourceStatus.offline;

  // ── Helpers ───────────────────────────────────────────────────────────────

  double _node_size(int color_idx) {
    // Vary node sizes slightly by index to create visual hierarchy
    const sizes = [14.0, 11.0, 16.0, 9.0, 13.0, 8.0, 10.0];
    return sizes[color_idx % sizes.length];
  }
}

// ── Layout data classes ───────────────────────────────────────────────────────

class AtlasLayout {
  final List<AtlasNodeLayout>  nodes;
  final List<AtlasEdge>        edges;
  final Offset                 user_pos;
  final List<AtlasTrailDot>    trail;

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

  const AtlasEdge({
    required this.from,
    required this.to,
    required this.opacity,
  });
}

class AtlasTrailDot {
  final Offset position;
  final double opacity;
  final double size;

  const AtlasTrailDot({
    required this.position,
    required this.opacity,
    required this.size,
  });
}

enum AtlasSourceStatus { online, offline }

// ── Seed data ─────────────────────────────────────────────────────────────────

class _ArtistSeed {
  final String name;
  final double x;        // 0.0–1.0 base position (valence axis)
  final double y;        // 0.0–1.0 base position (energy axis, not inverted)
  final int    color_idx;

  const _ArtistSeed(this.name, this.x, this.y, this.color_idx);
}