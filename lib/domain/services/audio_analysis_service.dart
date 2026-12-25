import 'dart:async';
import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../../data/models/song_model.dart';
import '../../data/remote/apple_music_service.dart';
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

class PlaybackProgress {
  final Duration position;
  final Duration duration;

  const PlaybackProgress({
    this.position = Duration.zero,
    this.duration = Duration.zero,
  });

  double get fraction {
    if (duration <= Duration.zero) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  PlaybackProgress copyWith({Duration? position, Duration? duration}) =>
      PlaybackProgress(
        position: position ?? this.position,
        duration: duration ?? this.duration,
      );
}

class AudioAnalysisService {
  AudioAnalysisService._() {
    // The network player owns a real completion event. Clear the shared key so
    // the sleeve returns to its play state when the track ends.
    _preview_player.playerStateStream.listen((state) {
      if (state.processingState != ProcessingState.completed) return;
      // A native fallback may be playing behind a stale URL key; that player
      // owns the key until its own completion or an explicit stop.
      if (_native_local_playing || _music_kit_playing) return;
      final completedKey = _active_preview_key;
      _preview_playing = false;
      if ((completedKey ?? '').startsWith('url:')) {
        _set_active_preview(null);
        playback_progress.value = const PlaybackProgress();
        if (completedKey != null) _playback_completed.add(completedKey);
      }
      unawaited(_restore_ambient_session());
    });

    _preview_player.positionStream.listen((position) {
      if (!_preview_playing) return;
      final duration = _preview_player.duration ?? _current_duration;
      playback_progress.value = PlaybackProgress(
        position: position,
        duration: duration,
      );
    });

    _preview_player.durationStream.listen((duration) {
      if (!_preview_playing || duration == null) return;
      _current_duration = duration;
      playback_progress.value = playback_progress.value.copyWith(
        duration: duration,
      );
    });
  }
  static final AudioAnalysisService instance = AudioAnalysisService._();

  final AudioPlayer      _preview_player  = AudioPlayer();
  final AudioPlayer      _cleanser_player = AudioPlayer();
  final AcousticCacheDao _cache_dao       = AcousticCacheDao();

  /// The audio source currently playing for the sleeve, or null. The UI listens
  /// to this rather than owning a second playback flag.
  final ValueNotifier<String?> active_preview_key = ValueNotifier<String?>(null);
  String? _active_preview_key;
  bool    _preview_playing       = false;
  bool    _native_local_playing  = false;
  bool    _music_kit_playing     = false;
  bool    _cleanser_playing      = false;
  int     _playback_generation   = 0;
  bool    _preview_session_active = false;

  /// The sleeve's live playhead. One notifier serves the Clear card and the
  /// Mix sheet; the source key stays on active_preview_key.
  final ValueNotifier<PlaybackProgress> playback_progress =
      ValueNotifier<PlaybackProgress>(const PlaybackProgress());

  final StreamController<String?> _playback_completed =
      StreamController<String?>.broadcast();

  /// Emits the active source key when a track reaches its end. The Mix sheet
  /// uses it to advance without an arbitrary 30-second timer.
  Stream<String?> get playback_completed => _playback_completed.stream;

  Duration _current_duration = Duration.zero;
  Timer? _native_progress_timer;
  bool _native_poll_in_flight = false;
  bool _native_seen_playing = false;
  bool _ear_bath_session_active = false;
  _EssentiaMode _essentia_mode   = _EssentiaMode.disabled;

  /// Foreground media uses the playback category so it is audible with the
  /// ring switch silent. The preview ducks other apps; the ear bath mixes with
  /// them so it still feels like a room, but it no longer lands on the silent
  /// ambient route (which made it inaudible on a muted phone).
  static const _preview_session = AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.playback,
    avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
    avAudioSessionMode: AVAudioSessionMode.defaultMode,
    androidAudioAttributes: AndroidAudioAttributes(
      contentType: AndroidAudioContentType.music,
      usage: AndroidAudioUsage.media,
    ),
    androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
  );
  static const _ear_bath_session = AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.playback,
    avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
    avAudioSessionMode: AVAudioSessionMode.defaultMode,
    androidAudioAttributes: AndroidAudioAttributes(
      contentType: AndroidAudioContentType.music,
      usage: AndroidAudioUsage.media,
    ),
    androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
  );
  static const _ambient_session = AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.ambient,
    avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
    avAudioSessionMode: AVAudioSessionMode.defaultMode,
    androidAudioAttributes: AndroidAudioAttributes(
      contentType: AndroidAudioContentType.music,
      usage: AndroidAudioUsage.media,
    ),
    androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
  );

  Future<void> _session_queue = Future<void>.value();

  /// Serialise audio-session changes. A cold preview, an ear-bath start and a
  /// previous screen's async restore can otherwise finish out of order and let
  /// the stale ambient configuration silence the new playback.
  Future<void> _configureSession(AudioSessionConfiguration config) {
    final next = _session_queue.then((_) async {
      try {
        final session = await AudioSession.instance;
        await session.configure(config);
      } catch (error) {
        debugPrint('Audio session configuration failed: $error');
      }
    });
    _session_queue = next;
    return next;
  }

  Future<void> _activate_preview_session() async {
    if (_preview_session_active) return;
    _preview_session_active = true;
    _ear_bath_session_active = false;
    await _configureSession(_preview_session);
  }

  Future<void> _activate_ear_bath_session() async {
    if (_ear_bath_session_active) return;
    _ear_bath_session_active = true;
    _preview_session_active = false;
    await _configureSession(_ear_bath_session);
  }

  Future<void> _restore_ambient_session() async {
    if (!_preview_session_active && !_ear_bath_session_active) return;
    _preview_session_active = false;
    _ear_bath_session_active = false;
    await _configureSession(_ambient_session);
  }

  /// A stable identity for the audio source behind a song. Network previews
  /// are keyed by URL; local Apple Music items by their persistent ID.
  static String preview_key_for(SongModel song) {
    final url = song.preview_url;
    if (url != null && url.isNotEmpty) return 'url:$url';
    final id = song.apple_music_id ?? song.spotify_id;
    return 'local:$id';
  }

  /// Downloaded Apple items use the native media-library player. A row merged
  /// with its MusicKit library twin keeps the local primary key while taking
  /// networked artwork and the MusicKit id, so it is still a downloaded item:
  /// the key and the MusicKit id now differ. A pure MusicKit row has both ids
  /// equal and must stay on the streaming/preview path.
  static bool is_local_apple_song(SongModel song) {
    if (song.source_service != 'apple_music') return false;
    if (song.album_art_url?.startsWith('mpmedia://') ?? false) return true;
    final apple = song.apple_music_id;
    return apple != null && apple.isNotEmpty && apple != song.spotify_id;
  }

  void _set_active_preview(String? key) {
    _active_preview_key = key;
    active_preview_key.value = key;
  }

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    _essentia_mode = _EssentiaMode.disabled;
    // To activate WASM: _essentia_mode = _EssentiaMode.wasm;
    // To activate FFI:  _essentia_mode = _EssentiaMode.ffi;
    debugPrint('Essentia mode: ${_essentia_mode.name}');
  }

  // ── Preview playback ──────────────────────────────────────────────────────

  Future<bool> play_preview(SongModel song) async {
    await stop_preview();
    final generation = ++_playback_generation;
    final key = preview_key_for(song);
    await _activate_preview_session();

    // Full playback first: the user's MusicKit account can carry Apple Music
    // and most Spotify catalogue tracks. The sleeve no longer stops at an
    // arbitrary 30 seconds.
    if (Platform.isIOS) {
      if (await _start_music_kit(song, key, generation)) return true;
      if (generation != _playback_generation) return false;
    }

    // A downloaded local copy is the next best full-length source. This sits
    // before the 30-second network preview so a downloaded Apple track is not
    // downgraded when the streaming account cannot play it.
    if (Platform.isIOS && is_local_apple_song(song)) {
      // For a merged row spotify_id remains the MPMedia persistent id while
      // apple_music_id is the MusicKit id; the local player needs the former.
      final id = song.spotify_id;
      bool started = false;
      try {
        started = await AppleMusicService.instance.play_local(id);
      } catch (error, stack) {
        debugPrint('Local Apple playback failed: $error\n$stack');
      }
      if (generation != _playback_generation) {
        if (started) await AppleMusicService.instance.stop_local();
        return false;
      }
      if (started) {
        _native_local_playing = true;
        _set_active_preview(key);
        _start_native_progress(
          Duration(milliseconds: song.duration_ms ?? 0),
        );
        return true;
      }
    }

    final url = song.preview_url;
    if (url != null && url.isNotEmpty) {
      final started = await _play_network_preview(url, key, generation);
      if (started) return true;
    }
    if (generation != _playback_generation) return false;
    return _fail_preview(generation);
  }

  Future<bool> _start_music_kit(
    SongModel song,
    String key,
    int generation,
  ) async {
    bool started = false;
    try {
      started = await AppleMusicService.instance.play_song(
        title: song.title,
        artist: song.artist,
      );
    } catch (error, stack) {
      debugPrint('MusicKit preview failed: $error\n$stack');
    }
    if (generation != _playback_generation) {
      if (started) await AppleMusicService.instance.stop_song();
      return false;
    }
    if (!started) return false;
    _music_kit_playing = true;
    _set_active_preview(key);
    _start_native_progress(
      Duration(milliseconds: song.duration_ms ?? 0),
    );
    return true;
  }

  void _start_native_progress(Duration duration) {
    _current_duration = duration;
    _native_seen_playing = false;
    _native_poll_in_flight = false;
    playback_progress.value = PlaybackProgress(
      position: Duration.zero,
      duration: duration,
    );
    _native_progress_timer?.cancel();
    _native_progress_timer = Timer.periodic(
      const Duration(milliseconds: 400),
      (_) => unawaited(_poll_native_state()),
    );
  }

  Future<void> _poll_native_state() async {
    if (_native_poll_in_flight) return;
    if (!_music_kit_playing && !_native_local_playing) return;
    final generation = _playback_generation;
    _native_poll_in_flight = true;
    try {
      final state = await AppleMusicService.instance.get_playback_state();
      if (generation != _playback_generation) return;
      if (!_music_kit_playing && !_native_local_playing) return;
      if (state == null) return;

      if (state.isPlaying) _native_seen_playing = true;
      if (_native_seen_playing && state.status == 'stopped') {
        await _complete_native(generation);
        return;
      }

      final duration = state.duration > Duration.zero
          ? state.duration
          : _current_duration;
      if (duration > Duration.zero) _current_duration = duration;
      var position = state.position;
      if (position < Duration.zero) position = Duration.zero;
      if (_current_duration > Duration.zero && position > _current_duration) {
        position = _current_duration;
      }
      playback_progress.value = PlaybackProgress(
        position: position,
        duration: _current_duration,
      );
    } catch (error, stack) {
      debugPrint('Native playback poll failed: $error\n$stack');
    } finally {
      _native_poll_in_flight = false;
    }
  }

  Future<void> _complete_native(int generation) async {
    if (generation != _playback_generation) return;
    final completedKey = _active_preview_key;
    final hadMusicKit = _music_kit_playing;
    final hadLocal = _native_local_playing;
    if (!hadMusicKit && !hadLocal) return;

    _native_progress_timer?.cancel();
    _native_progress_timer = null;
    _music_kit_playing = false;
    _native_local_playing = false;
    _set_active_preview(null);
    playback_progress.value = const PlaybackProgress();
    _current_duration = Duration.zero;

    if (hadMusicKit) {
      try {
        await AppleMusicService.instance.stop_song();
      } catch (error) {
        debugPrint('MusicKit completion stop error: $error');
      }
    }
    if (hadLocal) {
      try {
        await AppleMusicService.instance.stop_local();
      } catch (error) {
        debugPrint('Local completion stop error: $error');
      }
    }
    await _restore_ambient_session();
    if (completedKey != null) _playback_completed.add(completedKey);
  }

  Future<void> seek_to(Duration position) async {
    if (position < Duration.zero) position = Duration.zero;
    if (_music_kit_playing || _native_local_playing) {
      if (_current_duration > Duration.zero && position > _current_duration) {
        position = _current_duration;
      }
      await AppleMusicService.instance.seek_playback(position);
      playback_progress.value = PlaybackProgress(
        position: position,
        duration: _current_duration,
      );
      return;
    }
    if (_preview_playing) {
      final duration = _preview_player.duration ?? _current_duration;
      if (duration > Duration.zero && position > duration) position = duration;
      await _preview_player.seek(position);
      playback_progress.value = PlaybackProgress(
        position: position,
        duration: duration,
      );
    }
  }

  Future<bool> _fail_preview(int generation) async {
    if (generation == _playback_generation) {
      await _restore_ambient_session();
    }
    return false;
  }

  Future<bool> _play_network_preview(
    String url,
    String key,
    int generation,
  ) async {
    try {
      await _preview_player.setUrl(url);
      if (generation != _playback_generation) {
        await _preview_player.stop();
        return false;
      }
      _preview_playing = true;
      _current_duration =
          _preview_player.duration ??
          playback_progress.value.duration;
      _set_active_preview(key);
      playback_progress.value = PlaybackProgress(
        position: Duration.zero,
        duration: _current_duration,
      );
      // just_audio's play() future completes when playback stops, not when it
      // starts. Do not await it or the play button stays in loading forever.
      unawaited(_preview_player.play().catchError((Object error, StackTrace stack) {
        _preview_playing = false;
        if (_active_preview_key == key) _set_active_preview(null);
        if (generation == _playback_generation &&
            !_native_local_playing &&
            !_music_kit_playing) {
          unawaited(_restore_ambient_session());
        }
        debugPrint('Preview playback error: $error\n$stack');
      }));
      return true;
    } catch (e) {
      _preview_playing = false;
      if (_active_preview_key == key) _set_active_preview(null);
      debugPrint('Preview playback error: $e');
      return false;
    }
  }

  /// Plays a preview directly from a URL — used by the Discover tab
  /// where recommendations are RecSongModel, not SongModel.
  Future<bool> play_preview_url(String url) async {
    if (url.isEmpty) return false;
    await stop_preview();
    final generation = ++_playback_generation;
    await _activate_preview_session();
    final started = await _play_network_preview(url, 'url:$url', generation);
    if (!started) return _fail_preview(generation);
    return true;
  }

  Future<void> stop_preview() async {
    _playback_generation++;
    _native_progress_timer?.cancel();
    _native_progress_timer = null;
    _native_poll_in_flight = false;
    _native_seen_playing = false;
    final had_network = _preview_playing;
    final had_native = _native_local_playing;
    final had_music_kit = _music_kit_playing;
    _preview_playing = false;
    _native_local_playing = false;
    _music_kit_playing = false;
    _set_active_preview(null);
    playback_progress.value = const PlaybackProgress();
    _current_duration = Duration.zero;

    if (had_network) {
      try {
        await _preview_player.stop();
      } catch (error) {
        debugPrint('Preview stop error: $error');
      }
    }
    if (had_native) {
      try {
        await AppleMusicService.instance.stop_local();
      } catch (error) {
        debugPrint('Local preview stop error: $error');
      }
    }
    if (had_music_kit) {
      try {
        await AppleMusicService.instance.stop_song();
      } catch (error) {
        debugPrint('MusicKit preview stop error: $error');
      }
    }
    await _restore_ambient_session();
  }

  Future<void> pause_preview() async {
    if (_native_local_playing) {
      await AppleMusicService.instance.pause_local();
      return;
    }
    if (_music_kit_playing) {
      await AppleMusicService.instance.pause_song();
      return;
    }
    if (_preview_playing) await _preview_player.pause();
  }

  Future<void> resume_preview() async {
    if (_native_local_playing) {
      await AppleMusicService.instance.resume_local();
      return;
    }
    if (_music_kit_playing) {
      await AppleMusicService.instance.resume_song();
      return;
    }
    if (_preview_playing) await _preview_player.play();
  }

  bool get is_preview_playing =>
      _preview_playing || _native_local_playing || _music_kit_playing;

  Stream<Duration>    get preview_position_stream => _preview_player.positionStream;
  Stream<PlayerState> get preview_state_stream    => _preview_player.playerStateStream;

  // ── Ear bath ──────────────────────────────────────────────────────────────

  Future<void> play_cleanser() async {
    await stop_preview();
    await _activate_ear_bath_session();
    try {
      await _cleanser_player.setAsset('assets/audio/ear_bath_ambient.mp3');
      _cleanser_playing = true;
      unawaited(_cleanser_player.play().catchError((Object error, StackTrace stack) {
        _cleanser_playing = false;
        debugPrint('Cleanser audio error: $error\n$stack');
      }));
    } catch (e) {
      debugPrint('Cleanser audio error: $e');
      _cleanser_playing = false;
      await _restore_ambient_session();
    }
  }

  Future<void> stop_cleanser() async {
    if (_cleanser_playing) {
      await _cleanser_player.stop();
      _cleanser_playing = false;
    }
    await _restore_ambient_session();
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
    await stop_preview();
    await _preview_player.dispose();
    await _cleanser_player.dispose();
  }
}