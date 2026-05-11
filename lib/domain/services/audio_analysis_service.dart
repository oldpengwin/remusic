import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../../data/models/song_model.dart';
import '../../data/local/acoustic_cache_dao.dart';
import '../../data/local/database_helper.dart';

// Audio analysis service — fully on-device, zero external API dependencies.
//
// Feature resolution pipeline (priority order):
//   1. audio_features cache (SQLite) — instant, any source
//   2. AcousticBrainz local DB (shipped asset) — fast, always offline
//   3. Essentia on-device analysis of 30s preview — network for preview
//      download only, no feature data leaves the device
//
// AcousticBrainz DB schema (assets/data/acoustic_brainz_subset.db):
//   spotify_to_mbid: spotify_id → mbid cross-reference
//   acousticbrainz:  mbid → full 27-column feature set
//
// All 13 continuous features are read from the AB asset on a cache miss
// (valence, energy, danceability, acousticness + 9 extended mood columns).
// Genre, rhythm, MIREX cluster are text/integer columns — also fully read.
// bpm and musical_key are NULL in the AB asset — populated by Essentia only.
//
// Essentia integration (path A — WASM, path B — FFI):
//   Both paths are stubbed and documented below.
//   Activate by setting _essentia_mode in init().

enum _EssentiaMode { disabled, wasm, ffi }

class AudioAnalysisService {
  AudioAnalysisService._();
  static final AudioAnalysisService instance = AudioAnalysisService._();

  final AudioPlayer      _preview_player  = AudioPlayer();
  final AudioPlayer      _cleanser_player = AudioPlayer();
  final AcousticCacheDao _cache_dao       = AcousticCacheDao();

  bool          _preview_playing  = false;
  bool          _cleanser_playing = false;
  _EssentiaMode _essentia_mode    = _EssentiaMode.disabled;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    _essentia_mode = _EssentiaMode.disabled;
    // To activate WASM: _essentia_mode = _EssentiaMode.wasm;
    // To activate FFI:  _essentia_mode = _EssentiaMode.ffi;
    debugPrint('Essentia mode: ${_essentia_mode.name}');
  }

  // ── Preview playback ──────────────────────────────────────────────────────

  Future<bool> play_preview(SongModel song) async {
    if (song.preview_url == null || song.preview_url!.isEmpty) return false;
    try {
      await stop_preview();
      await _preview_player.setUrl(song.preview_url!);
      await _preview_player.play();
      _preview_playing = true;
      return true;
    } catch (e) {
      debugPrint('Preview playback error: $e');
      _preview_playing = false;
      return false;
    }
  }


  /// Plays a preview directly from a URL — used by the Discover tab
  /// where recommendations are RecSongModel, not SongModel.
  Future<bool> play_preview_url(String url) async {
    if (url.isEmpty) return false;
    try {
      await stop_preview();
      await _preview_player.setUrl(url);
      await _preview_player.play();
      _preview_playing = true;
      return true;
    } catch (e) {
      debugPrint('Preview URL playback error: $e');
      _preview_playing = false;
      return false;
    }
  }

  Future<void> stop_preview() async {
    if (_preview_playing) {
      await _preview_player.stop();
      _preview_playing = false;
    }
  }

  Future<void> pause_preview() async {
    if (_preview_playing) await _preview_player.pause();
  }

  Future<void> resume_preview() async {
    if (_preview_playing) await _preview_player.play();
  }

  bool get is_preview_playing =>
      _preview_playing && _preview_player.playing;

  Stream<Duration>    get preview_position_stream => _preview_player.positionStream;
  Stream<PlayerState> get preview_state_stream    => _preview_player.playerStateStream;

  // ── Ear bath ──────────────────────────────────────────────────────────────

  Future<void> play_cleanser() async {
    try {
      await _cleanser_player.setAsset('assets/audio/ear_bath_ambient.mp3');
      await _cleanser_player.play();
      _cleanser_playing = true;
    } catch (e) {
      debugPrint('Cleanser audio error: $e');
      _cleanser_playing = false;
    }
  }

  Future<void> stop_cleanser() async {
    if (_cleanser_playing) {
      await _cleanser_player.stop();
      _cleanser_playing = false;
    }
  }

  bool get is_cleanser_playing =>
      _cleanser_playing && _cleanser_player.playing;

  // ── Feature resolution pipeline ───────────────────────────────────────────

  Future<AudioFeaturesModel?> resolve_features({
    required String  spotify_id,
    String?          preview_url,
  }) async {
    // 1. Cache — fastest path, covers all previously resolved tracks
    final cached = await _cache_dao.fetch(spotify_id);
    if (cached != null) return cached;

    // 2. AcousticBrainz local DB
    final ab = await _lookup_acousticbrainz(spotify_id);
    if (ab != null) {
      await _cache_dao.upsert(ab);
      return ab;
    }

    // 3. Essentia on-device analysis
    if (_essentia_mode != _EssentiaMode.disabled && preview_url != null) {
      final essentia = await _analyse_via_essentia(
        spotify_id:  spotify_id,
        preview_url: preview_url,
      );
      if (essentia != null) {
        await _cache_dao.upsert(essentia);
        return essentia;
      }
    }

    return null;
  }

  // ── AcousticBrainz lookup ─────────────────────────────────────────────────

  // Reads the full 27-column feature set from the shipped AB asset.
  //
  // Column names in the DB (from build_acousticbrainz_db.py SCHEMA):
  //   Core:     valence, energy, danceability, acousticness
  //   Extended: mood_relaxed, mood_sad, mood_electronic, mood_aggressive,
  //             mood_party, timbre_bright, tonal, instrumentalness
  //   Genre:    genre_dortmund, genre_dortmund_prob, genre_electronic,
  //             genre_electronic_prob, genre_rosamerica, genre_rosamerica_prob,
  //             genre_tzanetakis, genre_tzanetakis_prob
  //   Rhythm:   rhythm_style, rhythm_style_prob
  //   MIREX:    mirex_cluster, mirex_cluster_prob
  //   Low-level:bpm (NULL in AB), musical_key (NULL in AB, NOT 'key')
  //
  // bpm and musical_key are always NULL in the AB asset — they are populated
  // only by Essentia on-device analysis (source_priority = 2).

  Future<AudioFeaturesModel?> _lookup_acousticbrainz(String spotify_id) async {
    final ab_db = await DatabaseHelper.open_acoustic_brainz();
    if (ab_db == null) return null;

    try {
      // Step 1: cross-reference Spotify ID → MBID
      final xref = await ab_db.rawQuery(
        'SELECT mbid FROM spotify_to_mbid WHERE spotify_id = ? LIMIT 1',
        [spotify_id],
      );
      if (xref.isEmpty) return null;

      final mbid = xref.first['mbid'] as String?;
      if (mbid == null) return null;

      // Step 2: fetch the full feature row by MBID
      final rows = await ab_db.rawQuery(
        'SELECT * FROM acousticbrainz WHERE mbid = ? LIMIT 1',
        [mbid],
      );
      if (rows.isEmpty) return null;

      final row = rows.first;

      return AudioFeaturesModel(
        spotify_id:      spotify_id,

        // ── Core taste vector ──────────────────────────────────────────────
        valence:         _to_double(row['valence'],      0.5),
        energy:          _to_double(row['energy'],       0.5),
        danceability:    _to_double(row['danceability'], 0.5),
        acousticness:    _to_double(row['acousticness'], 0.5),

        // ── Extended mood features ─────────────────────────────────────────
        mood_relaxed:    _to_double(row['mood_relaxed'],    0.5),
        mood_sad:        _to_double(row['mood_sad'],        0.5),
        mood_electronic: _to_double(row['mood_electronic'], 0.5),
        mood_aggressive: _to_double(row['mood_aggressive'], 0.5),
        mood_party:      _to_double(row['mood_party'],      0.5),
        timbre_bright:   _to_double(row['timbre_bright'],   0.5),
        tonal:           _to_double(row['tonal'],           0.5),
        instrumentalness:_to_double(row['instrumentalness'],0.5),

        // ── Genre classifiers ──────────────────────────────────────────────
        genre_dortmund:        row['genre_dortmund']       as String?,
        genre_dortmund_prob:   _to_double_or_null(row['genre_dortmund_prob']),
        genre_electronic:      row['genre_electronic']     as String?,
        genre_electronic_prob: _to_double_or_null(row['genre_electronic_prob']),
        genre_rosamerica:      row['genre_rosamerica']     as String?,
        genre_rosamerica_prob: _to_double_or_null(row['genre_rosamerica_prob']),
        genre_tzanetakis:      row['genre_tzanetakis']     as String?,
        genre_tzanetakis_prob: _to_double_or_null(row['genre_tzanetakis_prob']),

        // ── Rhythm ────────────────────────────────────────────────────────
        rhythm_style:     row['rhythm_style']      as String?,
        rhythm_style_prob:_to_double_or_null(row['rhythm_style_prob']),

        // ── MIREX mood cluster ─────────────────────────────────────────────
        mirex_cluster:     row['mirex_cluster']     as int?,
        mirex_cluster_prob:_to_double_or_null(row['mirex_cluster_prob']),

        // ── Low-level: NULL in AB asset, populated by Essentia only ───────
        // Column is 'musical_key' in DB — NOT 'key'
        bpm:         null,
        musical_key: row['musical_key'] as int?,

        source:          'acousticbrainz',
        source_priority: 0,
        last_updated:    DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      debugPrint('AcousticBrainz lookup error: $e');
      return null;
    } finally {
      await ab_db.close();
    }
  }

  // ── Essentia on-device analysis ───────────────────────────────────────────

  Future<AudioFeaturesModel?> _analyse_via_essentia({
    required String spotify_id,
    required String preview_url,
  }) async {
    File? preview_file;
    try {
      preview_file = await _download_preview(preview_url, spotify_id);
      if (preview_file == null) return null;

      final bytes = await preview_file.readAsBytes();

      return await _analyse_audio_buffer(
        spotify_id:  spotify_id,
        audio_bytes: bytes,
      );
    } catch (e) {
      debugPrint('Essentia analysis error: $e');
      return null;
    } finally {
      if (preview_file != null) await _delete_preview(preview_file);
    }
  }

  Future<AudioFeaturesModel?> _analyse_audio_buffer({
    required String     spotify_id,
    required Uint8List  audio_bytes,
  }) async {
    switch (_essentia_mode) {
      case _EssentiaMode.wasm:
        return _analyse_wasm(spotify_id: spotify_id, audio_bytes: audio_bytes);
      case _EssentiaMode.ffi:
        return _analyse_ffi(spotify_id: spotify_id, audio_bytes: audio_bytes);
      case _EssentiaMode.disabled:
        return null;
    }
  }

  // ── Essentia WASM implementation ──────────────────────────────────────────
  // Activate by:
  //   1. Adding to pubspec.yaml:  flutter_js: ^0.7.0
  //   2. Adding assets:
  //        assets/essentia/essentia-extractor.js
  //        assets/essentia/essentia.js-model.wasm
  //   3. Setting: _essentia_mode = _EssentiaMode.wasm;
  //
  // The JS extractor must accept base64 audio + sample rate and return JSON:
  //   { bpm, key, energy, danceability, acousticness, valence }
  // where key is a chromatic integer 0–11.

  Future<AudioFeaturesModel?> _analyse_wasm({
    required String    spotify_id,
    required Uint8List audio_bytes,
  }) async {
    // import 'package:flutter_js/flutter_js.dart';
    // final js_runtime = getJavascriptRuntime();
    // final extractor_js = await rootBundle.loadString('assets/essentia/essentia-extractor.js');
    // js_runtime.evaluate(extractor_js);
    // final b64 = base64Encode(audio_bytes);
    // final result = js_runtime.evaluate('extractFeatures("$b64", 22050)');
    // final json = jsonDecode(result.stringResult);
    // return _map_essentia_result(spotify_id, json);
    debugPrint('Essentia WASM: not yet activated — add flutter_js to pubspec');
    return null;
  }

  // ── Essentia FFI implementation ───────────────────────────────────────────
  // Activate by:
  //   1. Compiling Essentia to .a (iOS) + .so (Android) via CMake
  //   2. Placing:
  //        ios/Frameworks/libessentia.a
  //        android/app/src/main/jniLibs/arm64-v8a/libessentia.so
  //   3. Implementing lib/core/ffi/essentia_bindings.dart
  //   4. Setting: _essentia_mode = _EssentiaMode.ffi;
  //
  // C wrapper must expose:
  //   EssentiaFeatures* analyse_audio(const float* samples, int count, int rate);
  //   void free_features(EssentiaFeatures* features);

  Future<AudioFeaturesModel?> _analyse_ffi({
    required String    spotify_id,
    required Uint8List audio_bytes,
  }) async {
    // import 'dart:ffi';
    // import 'package:ffi/ffi.dart';
    // import '../../core/ffi/essentia_bindings.dart';
    // final bindings = EssentiaBindings();
    // final samples  = _decode_mp3_to_float32(audio_bytes);
    // final result   = bindings.analyse_audio(samples.data, samples.length, 22050);
    // final features = _map_essentia_result(spotify_id, result);
    // bindings.free_features(result);
    // return features;
    debugPrint('Essentia FFI: not yet activated — compile native library first');
    return null;
  }

  // ── Essentia result mapper ────────────────────────────────────────────────

  // Maps Essentia output (WASM or FFI) into AudioFeaturesModel.
  // Essentia populates only the 4 core dimensions + bpm + musical_key.
  // Extended mood / genre / rhythm / MIREX columns are left at defaults (0.5/null)
  // — they will be filled if an AcousticBrainz row exists for the same track.
  // source_priority = 2 so Essentia data supersedes both AB (0) and packets (1).

  AudioFeaturesModel? _map_essentia_result(
    String               spotify_id,
    Map<String, dynamic> result,
  ) {
    try {
      return AudioFeaturesModel(
        spotify_id:      spotify_id,
        valence:         _to_double(result['valence'],      0.5).clamp(0.0, 1.0),
        energy:          _to_double(result['energy'],       0.5).clamp(0.0, 1.0),
        danceability:    _to_double(result['danceability'], 0.5).clamp(0.0, 1.0),
        acousticness:    _to_double(result['acousticness'], 0.5).clamp(0.0, 1.0),
        bpm:             result['bpm']   != null ? (result['bpm'] as num).toDouble() : null,
        musical_key:     result['key']   as int?,  // Essentia returns 'key' (0-11)
        source:          'essentia',
        source_priority: 2,
        last_updated:    DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      debugPrint('Essentia result mapping error: $e');
      return null;
    }
  }

  // ── Preview download / cleanup ────────────────────────────────────────────

  Future<File?> _download_preview(String url, String spotify_id) async {
    try {
      final dir  = await getTemporaryDirectory();
      final path = p.join(dir.path, 'preview_$spotify_id.mp3');
      final file = File(path);
      if (await file.exists()) return file;

      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
      ));
      await dio.download(url, path);
      return file;
    } catch (e) {
      debugPrint('Preview download error: $e');
      return null;
    }
  }

  Future<void> _delete_preview(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('Preview delete error: $e');
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  double _to_double(dynamic v, double fallback) {
    if (v == null)   return fallback;
    if (v is double) return v;
    if (v is int)    return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  double? _to_double_or_null(dynamic v) {
    if (v == null)   return null;
    if (v is double) return v;
    if (v is int)    return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  // ── Dispose ───────────────────────────────────────────────────────────────

  Future<void> dispose() async {
    await _preview_player.dispose();
    await _cleanser_player.dispose();
  }
}