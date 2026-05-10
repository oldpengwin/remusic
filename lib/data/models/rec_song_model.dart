// A recommended track from the Discover tab.
// Sourced from Last.fm getSimilar + Musicae API features,
// scored against the user's taste vector.

enum RecSource { lastfm, spotify, acousticbrainz }

class RecSongModel {
  final String    id;
  final String    title;
  final String?   artist;
  final String?   album_art_url;
  final String?   preview_url;
  final RecSource source;

  // Audio features — may be null if not yet fetched
  final double?   valence;
  final double?   energy;
  final double?   danceability;
  final double?   acousticness;
  final double?   bpm;
  final int?      musical_key;

  // Computed match score (0.0–1.0) — set by taste_engine_service
  final double    match_score;

  // Match tag breakdown — set by taste_engine_service
  final List<RecTag> tags;

  // Whether this track will appear in the 'found using ReMusic' playlist
  final bool      adds_to_found_playlist;

  const RecSongModel({
    required this.id,
    required this.title,
    this.artist,
    this.album_art_url,
    this.preview_url,
    required this.source,
    this.valence,
    this.energy,
    this.danceability,
    this.acousticness,
    this.bpm,
    this.musical_key,
    this.match_score = 0.0,
    this.tags        = const [],
    this.adds_to_found_playlist = false,
  });

  // ── Display helpers ──────────────────────────────────────────────────────

  int get match_pct => (match_score * 100).round();

  String get source_display {
    switch (source) {
      case RecSource.lastfm:        return 'Last.fm';
      case RecSource.spotify:       return 'Spotify';
      case RecSource.acousticbrainz:return 'AcousticBrainz';
    }
  }

  String get key_display {
    if (musical_key == null) return '–';
    const names = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'];
    return names[musical_key! % 12];
  }

  String get bpm_display => bpm != null ? '${bpm!.round()} BPM' : '–';

  Map<String, double>? get feature_vector {
    if (valence == null || energy == null ||
        danceability == null || acousticness == null) return null;
    return {
      'valence':      valence!,
      'energy':       energy!,
      'danceability': danceability!,
      'acousticness': acousticness!,
    };
  }

  // ── Serialisation ────────────────────────────────────────────────────────

  factory RecSongModel.from_map(Map<String, dynamic> map) => RecSongModel(
        id:            map['id']            as String,
        title:         map['title']         as String,
        artist:        map['artist']        as String?,
        album_art_url: map['album_art_url'] as String?,
        preview_url:   map['preview_url']   as String?,
        source:        _source_from_str(map['source'] as String? ?? 'lastfm'),
        valence:       map['valence']        != null ? (map['valence']        as num).toDouble() : null,
        energy:        map['energy']         != null ? (map['energy']         as num).toDouble() : null,
        danceability:  map['danceability']   != null ? (map['danceability']   as num).toDouble() : null,
        acousticness:  map['acousticness']   != null ? (map['acousticness']   as num).toDouble() : null,
        bpm:           map['bpm']            != null ? (map['bpm']            as num).toDouble() : null,
        musical_key:   map['musical_key']    as int?,
        match_score:   map['match_score']    != null ? (map['match_score']    as num).toDouble() : 0.0,
        tags:          (map['tags']          as List<dynamic>?)
                           ?.map((t) => RecTag.from_map(t as Map<String, dynamic>))
                           .toList() ?? [],
        adds_to_found_playlist: map['adds_to_found_playlist'] as bool? ?? false,
      );

  RecSongModel copy_with({
    double?      match_score,
    List<RecTag>?tags,
    bool?        adds_to_found_playlist,
    String?      preview_url,
  }) => RecSongModel(
        id:                    id,
        title:                 title,
        artist:                artist,
        album_art_url:         album_art_url,
        preview_url:           preview_url  ?? this.preview_url,
        source:                source,
        valence:               valence,
        energy:                energy,
        danceability:          danceability,
        acousticness:          acousticness,
        bpm:                   bpm,
        musical_key:           musical_key,
        match_score:           match_score  ?? this.match_score,
        tags:                  tags         ?? this.tags,
        adds_to_found_playlist: adds_to_found_playlist ?? this.adds_to_found_playlist,
      );

  static RecSource _source_from_str(String s) {
    switch (s) {
      case 'spotify':        return RecSource.spotify;
      case 'acousticbrainz': return RecSource.acousticbrainz;
      default:               return RecSource.lastfm;
    }
  }

  @override
  bool operator ==(Object other) => other is RecSongModel && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'RecSongModel($id, $title, match=${match_pct}%)';
}

// ─────────────────────────────────────────────────────────────────────────────
// Match tags — explanations shown under recommendation scores
// ─────────────────────────────────────────────────────────────────────────────

class RecTag {
  final String label;
  final bool   is_positive; // positive = good match, negative = weak on that dimension

  const RecTag({required this.label, required this.is_positive});

  factory RecTag.from_map(Map<String, dynamic> map) => RecTag(
        label:       map['label']       as String,
        is_positive: map['is_positive'] as bool,
      );

  Map<String, dynamic> to_map() => {
        'label':       label,
        'is_positive': is_positive,
      };
}

// ─────────────────────────────────────────────────────────────────────────────
// Atlas node — an artist positioned in 2D taste space for the canvas
// ─────────────────────────────────────────────────────────────────────────────

class AtlasNode {
  final String name;
  final double x;        // 0.0–1.0 fraction of canvas width
  final double y;        // 0.0–1.0 fraction of canvas height
  final double size;     // logical pixels, derived from play count
  final int    color_idx;// indexes into a fixed palette in atlas_layout_service

  const AtlasNode({
    required this.name,
    required this.x,
    required this.y,
    required this.size,
    required this.color_idx,
  });
}

// Trail point for the user's historical position on the atlas
class AtlasTrailPoint {
  final double x;
  final double y;
  final int    timestamp; // unix ms

  const AtlasTrailPoint({
    required this.x,
    required this.y,
    required this.timestamp,
  });
}