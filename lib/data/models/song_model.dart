import '../../core/constants/app_dimensions.dart';
import '../../core/utils/dormancy_formula.dart';

// Represents a single track in the user's library.
// All fields map 1:1 to the songs table in database_helper.dart.
// Audio features are kept separate in AudioFeaturesModel and joined on demand.

class SongModel {
  final String  spotify_id;
  final String  title;
  final String  artist;
  final String? album;
  final String? album_art_url;
  final int?    duration_ms;
  final String? preview_url;
  final int     days_saved;
  final int     play_count;
  final int?    last_played_ts;
  final double  size_mb;
  final int     nostalgia_count;
  final int?    protected_until;
  final bool    is_deleted;
  final bool    is_kept;
  final String  source_service;
  final String? isrc;           // International Standard Recording Code — universal cross-service ID
  final String? apple_music_id; // MusicKit song.id — needed for Apple Music playlist operations
  final int?    added_at_ts;    // Unix ms — raw timestamp of when added to library

  const SongModel({
    required this.spotify_id,
    required this.title,
    required this.artist,
    this.album,
    this.album_art_url,
    this.duration_ms,
    this.preview_url,
    required this.days_saved,
    required this.play_count,
    this.last_played_ts,
    required this.size_mb,
    this.nostalgia_count = 0,
    this.protected_until,
    this.is_deleted = false,
    this.is_kept    = false,
    this.source_service = 'spotify',
    this.isrc,
    this.apple_music_id,
    this.added_at_ts,
  });

  /// The forgotten-library rank normalised to 0..1. Higher = more forgotten.
  double get priority_score => DormancyFormula.score(
        days_saved: days_saved,
        play_count: play_count,
      );

  /// 1-100 display value projected from the same Rattle contract.
  int get dormancy_index => DormancyFormula.index(
        days_saved: days_saved,
        play_count: play_count,
      );

  String get priority_display => '$dormancy_index';

  bool get is_protected {
    if (protected_until == null) return false;
    return DateTime.now().millisecondsSinceEpoch < protected_until!;
  }

  String get last_played_display {
    if (last_played_ts == null) return 'never';
    final now  = DateTime.now().millisecondsSinceEpoch;
    final diff = now - last_played_ts!;
    final days = diff ~/ (1000 * 60 * 60 * 24);
    if (days == 0) return 'today';
    if (days == 1) return 'yesterday';
    if (days < 30)  return '$days days ago';
    if (days < 365) {
      final months = days ~/ 30;
      return '$months month${months > 1 ? 's' : ''} ago';
    }
    final years = days ~/ 365;
    return '$years year${years > 1 ? 's' : ''} ago';
  }

  bool get is_loved => play_count >= 100;

  int get keeps_until_protected =>
      (AppDimensions.nostalgia_protect_cap - nostalgia_count)
          .clamp(0, AppDimensions.nostalgia_protect_cap);

  String get size_display {
    if (size_mb >= 1000) return '${(size_mb / 1000).toStringAsFixed(1)} GB';
    return '${size_mb.toStringAsFixed(1)} MB';
  }

  factory SongModel.from_map(Map<String, dynamic> map) => SongModel(
        spotify_id:      map['spotify_id']     as String,
        title:           map['title']          as String,
        artist:          map['artist']         as String,
        album:           map['album']          as String?,
        album_art_url:   map['album_art_url']  as String?,
        duration_ms:     map['duration_ms']    as int?,
        preview_url:     map['preview_url']    as String?,
        days_saved:      map['days_saved']     as int? ?? 0,
        play_count:      map['play_count']     as int? ?? 0,
        last_played_ts:  map['last_played_ts'] as int?,
        size_mb:        (map['size_mb']        as num? ?? 0).toDouble(),
        nostalgia_count: map['nostalgia_count']as int? ?? 0,
        protected_until: map['protected_until']as int?,
        is_deleted:     (map['is_deleted']     as int? ?? 0) == 1,
        is_kept:        (map['is_kept']        as int? ?? 0) == 1,
        source_service:  map['source_service'] as String? ?? 'spotify',
        isrc:            map['isrc']           as String?,
        apple_music_id:  map['apple_music_id'] as String?,
        added_at_ts:     map['added_at_ts']    as int?,
      );

  Map<String, dynamic> to_map() => {
        'spotify_id':     spotify_id,
        'title':          title,
        'artist':         artist,
        'album':          album,
        'album_art_url':  album_art_url,
        'duration_ms':    duration_ms,
        'preview_url':    preview_url,
        'days_saved':     days_saved,
        'play_count':     play_count,
        'last_played_ts': last_played_ts,
        'size_mb':        size_mb,
        'nostalgia_count':nostalgia_count,
        'protected_until':protected_until,
        'is_deleted':     is_deleted ? 1 : 0,
        'is_kept':        is_kept    ? 1 : 0,
        'source_service': source_service,
        'isrc':           isrc,
        'apple_music_id': apple_music_id,
        'added_at_ts':    added_at_ts,
      };

  SongModel copy_with({
    String? spotify_id, String? title, String? artist,
    String? album, String? album_art_url, int? duration_ms,
    String? preview_url, int? days_saved, int? play_count,
    int? last_played_ts, double? size_mb, int? nostalgia_count,
    int? protected_until, bool? is_deleted, bool? is_kept,
    String? source_service, String? isrc, String? apple_music_id,
    int? added_at_ts,
  }) => SongModel(
        spotify_id:      spotify_id      ?? this.spotify_id,
        title:           title           ?? this.title,
        artist:          artist          ?? this.artist,
        album:           album           ?? this.album,
        album_art_url:   album_art_url   ?? this.album_art_url,
        duration_ms:     duration_ms     ?? this.duration_ms,
        preview_url:     preview_url     ?? this.preview_url,
        days_saved:      days_saved      ?? this.days_saved,
        play_count:      play_count      ?? this.play_count,
        last_played_ts:  last_played_ts  ?? this.last_played_ts,
        size_mb:         size_mb         ?? this.size_mb,
        nostalgia_count: nostalgia_count ?? this.nostalgia_count,
        protected_until: protected_until ?? this.protected_until,
        is_deleted:      is_deleted      ?? this.is_deleted,
        is_kept:         is_kept         ?? this.is_kept,
        source_service:  source_service  ?? this.source_service,
        isrc:            isrc            ?? this.isrc,
        apple_music_id:  apple_music_id  ?? this.apple_music_id,
        added_at_ts:     added_at_ts     ?? this.added_at_ts,
      );

  @override
  bool operator ==(Object other) =>
      other is SongModel && other.spotify_id == spotify_id;

  @override
  int get hashCode => spotify_id.hashCode;

  @override
  String toString() => 'SongModel($spotify_id, $title, $artist)';
}

// ─────────────────────────────────────────────────────────────────────────────
// AudioFeaturesModel
//
// Full 27-column schema matching the AcousticBrainz SQLite asset.
// source_priority hierarchy:
//   0 = acousticbrainz  (shipped asset)
//   1 = packet          (Frikandel update)
//   2 = essentia        (on-device analysis, highest priority)
// ─────────────────────────────────────────────────────────────────────────────

class AudioFeaturesModel {
  final String  spotify_id;

  // ── Core taste vector (0–1) ──────────────────────────────────────────────
  final double  valence;          // mood_happy probability
  final double  energy;           // avg(mood_aggressive, mood_party)
  final double  danceability;     // danceability probability
  final double  acousticness;     // mood_acoustic probability

  // ── Extended mood features (0–1) ─────────────────────────────────────────
  final double  mood_relaxed;     // relaxed probability
  final double  mood_sad;         // sad probability
  final double  mood_electronic;  // electronic probability
  final double  mood_aggressive;  // aggressive probability
  final double  mood_party;       // party probability
  final double  timbre_bright;    // bright timbre probability
  final double  tonal;            // tonal probability (vs atonal)
  final double  instrumentalness; // instrumental probability

  // ── Genre classifiers ─────────────────────────────────────────────────────
  final String? genre_dortmund;         // alternative/blues/electronic/etc
  final double? genre_dortmund_prob;
  final String? genre_electronic;       // ambient/dnb/house/techno/trance
  final double? genre_electronic_prob;
  final String? genre_rosamerica;       // cla/dan/hip/jaz/pop/rhy/roc/spe
  final double? genre_rosamerica_prob;
  final String? genre_tzanetakis;       // blu/cla/cou/dis/hip/jaz/met/pop/reg/roc
  final double? genre_tzanetakis_prob;

  // ── Rhythm / mood cluster ─────────────────────────────────────────────────
  final String? rhythm_style;           // ChaChaCha/Jive/Samba/Tango/Waltz etc
  final double? rhythm_style_prob;
  final int?    mirex_cluster;          // 1–5 MIREX mood cluster
  final double? mirex_cluster_prob;

  // ── Low-level (populated by Essentia on-device, null from AB) ────────────
  final double? bpm;
  final int?    musical_key;            // chromatic 0–11

  // ── Source tracking ───────────────────────────────────────────────────────
  final String  source;           // 'acousticbrainz' | 'packet' | 'essentia'
  final int     source_priority;  // 0 | 1 | 2
  final int     last_updated;     // unix ms

  const AudioFeaturesModel({
    required this.spotify_id,
    required this.valence,
    required this.energy,
    required this.danceability,
    required this.acousticness,
    this.mood_relaxed     = 0.5,
    this.mood_sad         = 0.5,
    this.mood_electronic  = 0.5,
    this.mood_aggressive  = 0.5,
    this.mood_party       = 0.5,
    this.timbre_bright    = 0.5,
    this.tonal            = 0.5,
    this.instrumentalness = 0.5,
    this.genre_dortmund,
    this.genre_dortmund_prob,
    this.genre_electronic,
    this.genre_electronic_prob,
    this.genre_rosamerica,
    this.genre_rosamerica_prob,
    this.genre_tzanetakis,
    this.genre_tzanetakis_prob,
    this.rhythm_style,
    this.rhythm_style_prob,
    this.mirex_cluster,
    this.mirex_cluster_prob,
    this.bpm,
    this.musical_key,
    required this.source,
    required this.source_priority,
    required this.last_updated,
  });

  // ── Display helpers ───────────────────────────────────────────────────────

  String get key_display {
    if (musical_key == null) return '–';
    const names = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'];
    return names[musical_key! % 12];
  }

  String get bpm_display => bpm != null ? '${bpm!.round()} BPM' : '–';

  String get primary_genre => genre_dortmund ?? '–';

  String get mirex_display {
    if (mirex_cluster == null) return '–';
    const names = {
      1: 'Passionate',
      2: 'Cheerful',
      3: 'Brooding',
      4: 'Humorous',
      5: 'Aggressive',
    };
    return names[mirex_cluster] ?? 'Cluster $mirex_cluster';
  }

  Map<String, double> get feature_vector => {
    'valence':      valence,
    'energy':       energy,
    'danceability': danceability,
    'acousticness': acousticness,
  };

  Map<String, double> get extended_feature_vector => {
    'valence':         valence,
    'energy':          energy,
    'danceability':    danceability,
    'acousticness':    acousticness,
    'mood_relaxed':    mood_relaxed,
    'mood_sad':        mood_sad,
    'mood_electronic': mood_electronic,
    'mood_aggressive': mood_aggressive,
    'mood_party':      mood_party,
    'timbre_bright':   timbre_bright,
    'tonal':           tonal,
    'instrumentalness':instrumentalness,
  };

  static double _d(dynamic v, [double fallback = 0.5]) =>
      v != null ? (v as num).toDouble() : fallback;

  factory AudioFeaturesModel.from_map(Map<String, dynamic> map) =>
      AudioFeaturesModel(
        spotify_id:          map['spotify_id']           as String,
        valence:             _d(map['valence']),
        energy:              _d(map['energy']),
        danceability:        _d(map['danceability']),
        acousticness:        _d(map['acousticness']),
        mood_relaxed:        _d(map['mood_relaxed']),
        mood_sad:            _d(map['mood_sad']),
        mood_electronic:     _d(map['mood_electronic']),
        mood_aggressive:     _d(map['mood_aggressive']),
        mood_party:          _d(map['mood_party']),
        timbre_bright:       _d(map['timbre_bright']),
        tonal:               _d(map['tonal']),
        instrumentalness:    _d(map['instrumentalness']),
        genre_dortmund:      map['genre_dortmund']       as String?,
        genre_dortmund_prob: map['genre_dortmund_prob']  != null
            ? _d(map['genre_dortmund_prob']) : null,
        genre_electronic:    map['genre_electronic']     as String?,
        genre_electronic_prob: map['genre_electronic_prob'] != null
            ? _d(map['genre_electronic_prob']) : null,
        genre_rosamerica:    map['genre_rosamerica']     as String?,
        genre_rosamerica_prob: map['genre_rosamerica_prob'] != null
            ? _d(map['genre_rosamerica_prob']) : null,
        genre_tzanetakis:    map['genre_tzanetakis']     as String?,
        genre_tzanetakis_prob: map['genre_tzanetakis_prob'] != null
            ? _d(map['genre_tzanetakis_prob']) : null,
        rhythm_style:        map['rhythm_style']         as String?,
        rhythm_style_prob:   map['rhythm_style_prob']    != null
            ? _d(map['rhythm_style_prob']) : null,
        mirex_cluster:       map['mirex_cluster']        as int?,
        mirex_cluster_prob:  map['mirex_cluster_prob']   != null
            ? _d(map['mirex_cluster_prob']) : null,
        bpm:                 map['bpm']                  != null
            ? _d(map['bpm']) : null,
        musical_key:         map['musical_key']          as int?,
        source:              map['source']               as String? ?? 'acousticbrainz',
        source_priority:     map['source_priority']      as int?    ?? 0,
        last_updated:        map['last_updated']         as int?    ??
            DateTime.now().millisecondsSinceEpoch,
      );

  Map<String, dynamic> to_map() => {
        'spotify_id':            spotify_id,
        'valence':               valence,
        'energy':                energy,
        'danceability':          danceability,
        'acousticness':          acousticness,
        'mood_relaxed':          mood_relaxed,
        'mood_sad':              mood_sad,
        'mood_electronic':       mood_electronic,
        'mood_aggressive':       mood_aggressive,
        'mood_party':            mood_party,
        'timbre_bright':         timbre_bright,
        'tonal':                 tonal,
        'instrumentalness':      instrumentalness,
        'genre_dortmund':        genre_dortmund,
        'genre_dortmund_prob':   genre_dortmund_prob,
        'genre_electronic':      genre_electronic,
        'genre_electronic_prob': genre_electronic_prob,
        'genre_rosamerica':      genre_rosamerica,
        'genre_rosamerica_prob': genre_rosamerica_prob,
        'genre_tzanetakis':      genre_tzanetakis,
        'genre_tzanetakis_prob': genre_tzanetakis_prob,
        'rhythm_style':          rhythm_style,
        'rhythm_style_prob':     rhythm_style_prob,
        'mirex_cluster':         mirex_cluster,
        'mirex_cluster_prob':    mirex_cluster_prob,
        'bpm':                   bpm,
        'musical_key':           musical_key,
        'source':                source,
        'source_priority':       source_priority,
        'last_updated':          last_updated,
      };

  @override
  bool operator ==(Object other) =>
      other is AudioFeaturesModel && other.spotify_id == spotify_id;

  @override
  int get hashCode => spotify_id.hashCode;
}