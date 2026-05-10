import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/acoustic_cache_dao.dart';
import '../../data/local/taste_vector_dao.dart';
import '../../data/models/taste_vector_model.dart';
import '../../data/models/rec_song_model.dart';
import '../../data/models/song_model.dart';
import '../../data/remote/lastfm_api_service.dart';
import '../../domain/services/taste_engine_service.dart';
import '../../domain/services/audio_analysis_service.dart';

// Discovery repository — on-device only, no Musicae/Apify dependency.
//
// Feature resolution:
//   1. SQLite audio_features cache (any prior source)
//   2. AcousticBrainz local asset DB (shipped with app)
//   3. Essentia on-device analysis (when activated — uses preview URL)
//
// Recommendations:
//   1. Local dot-product SQL query against audio_features cache
//   2. Last.fm getSimilar (online, optional — requires user's own API key)
//
// No external feature API is called. All audio analysis happens on the
// user's device. No feature data is transmitted anywhere.

class DiscoveryRepository {
  DiscoveryRepository({
    TasteVectorDao?    taste_dao,
    AcousticCacheDao?  cache_dao,
    LastfmApiService?  lastfm,
    TasteEngineService?taste_engine,
    AudioAnalysisService? audio_service,
  })  : _taste_dao     = taste_dao     ?? TasteVectorDao(),
        _cache_dao     = cache_dao     ?? AcousticCacheDao(),
        _lastfm        = lastfm        ?? LastfmApiService.instance,
        _taste_engine  = taste_engine  ?? TasteEngineService(
                           taste_dao: taste_dao,
                           cache_dao: cache_dao,
                         ),
        _audio_service = audio_service ?? AudioAnalysisService.instance;

  final TasteVectorDao    _taste_dao;
  final AcousticCacheDao  _cache_dao;
  final LastfmApiService  _lastfm;
  final TasteEngineService _taste_engine;
  final AudioAnalysisService _audio_service;

  // ── Taste vector ──────────────────────────────────────────────────────────

  Future<TasteVectorModel> get_taste_vector() => _taste_dao.fetch();

  Future<TasteVectorModel> update_taste_on_keep(String spotify_id) =>
      _taste_engine.on_keep(spotify_id);

  // ── Recommendations ───────────────────────────────────────────────────────

  /// Fetches and scores recommendations using local data + optional Last.fm.
  ///
  /// Pipeline:
  ///   1. Dot-product SQL query against local audio_features cache
  ///   2. If Last.fm connected and online: merge similar tracks
  ///   3. Score all candidates against taste vector + slider weights
  ///   4. Return top 10
  Future<List<RecSongModel>> get_recommendations({
    required TasteVectorModel taste,
    required SliderWeights    weights,
    bool                      lastfm_connected = false,
    String?                   seed_track_name,
    String?                   seed_artist_name,
  }) async {
    final candidates = <RecSongModel>[];

    // 1. Local dot-product query (fast, always offline)
    final local_rows = await _cache_dao.query_recommendations(
      w_valence:         weights.valence      / 100.0,
      w_energy:          weights.energy       / 100.0,
      w_danceability:    weights.danceability / 100.0,
      w_acousticness:    weights.acousticness / 100.0,
      taste_valence:     taste.valence,
      taste_energy:      taste.energy,
      taste_danceability:taste.danceability,
      taste_acousticness:taste.acousticness,
      limit:             30,
    );

    for (final row in local_rows) {
      final id = row['spotify_id'] as String?;
      if (id == null) continue;
      candidates.add(RecSongModel(
        id:           id,
        title:        id,
        source:       RecSource.acousticbrainz,
        valence:      (row['valence']      as num?)?.toDouble(),
        energy:       (row['energy']       as num?)?.toDouble(),
        danceability: (row['danceability'] as num?)?.toDouble(),
        acousticness: (row['acousticness'] as num?)?.toDouble(),
        bpm:          (row['bpm']          as num?)?.toDouble(),
        musical_key:  row['musical_key']   as int?,
        match_score:  (row['match_score']  as num?)?.toDouble() ?? 0.0,
      ));
    }

    // 2. Last.fm similar tracks (online only, user's own API key)
    if (lastfm_connected &&
        seed_track_name  != null &&
        seed_artist_name != null) {
      final is_connected = await is_online();
      if (is_connected) {
        try {
          final lastfm_recs = await _lastfm.get_similar_tracks(
            track_name:  seed_track_name,
            artist_name: seed_artist_name,
            limit:       20,
          );
          for (final rec in lastfm_recs) {
            final is_dupe = candidates.any((c) =>
                c.title.toLowerCase() == rec.title.toLowerCase());
            if (!is_dupe) candidates.add(rec);
          }
        } catch (e) {
          debugPrint('Last.fm recommendations error: $e');
          // Non-fatal — local results are still returned
        }
      }
    }

    if (candidates.isEmpty) return [];

    // 3. Score all candidates against taste vector
    final scored = await _taste_engine.score_recommendations(
      candidates: candidates,
      weights:    weights,
    );

    return scored.take(10).toList();
  }

  // ── Feature resolution ────────────────────────────────────────────────────

  /// Resolves audio features for a single song using the on-device pipeline.
  /// [preview_url] is passed so Essentia can analyse it if AB has no data.
  Future<AudioFeaturesModel?> resolve_features({
    required String spotify_id,
    String?         preview_url,
  }) => _audio_service.resolve_features(
        spotify_id:  spotify_id,
        preview_url: preview_url,
      );

  /// Resolves features for a batch of songs — used to pre-fetch for the
  /// swipe stack's upcoming cards. Runs in parallel, non-blocking.
  Future<Map<String, AudioFeaturesModel>> resolve_features_batch(
    List<({String spotify_id, String? preview_url})> songs,
  ) async {
    final results = <String, AudioFeaturesModel>{};

    // Process in parallel — Essentia analysis is CPU-bound so limit
    // concurrent analyses to 3 to avoid starving the UI thread
    const batch_size = 3;
    for (int i = 0; i < songs.length; i += batch_size) {
      final batch = songs.sublist(
        i, (i + batch_size).clamp(0, songs.length),
      );
      final futures = batch.map((s) async {
        final f = await resolve_features(
          spotify_id:  s.spotify_id,
          preview_url: s.preview_url,
        );
        if (f != null) results[s.spotify_id] = f;
      });
      await Future.wait(futures);
    }

    return results;
  }

  // ── Frikandel packet merge ────────────────────────────────────────────────

  /// Merges a Frikandel packet update into the audio_features cache.
  /// source_priority = 1 (packet) — higher than acousticbrainz (0),
  /// lower than essentia on-device analysis (2).
  Future<void> merge_packet(List<Map<String, dynamic>> packet) async {
    final features = packet.map((item) {
      final id = item['id'] as String?;
      if (id == null) return null;
      return AudioFeaturesModel(
        spotify_id:      id,
        valence:         _safe_double(item['v'], 0.5),
        energy:          _safe_double(item['e'], 0.5),
        danceability:    _safe_double(item['d'], 0.5),
        acousticness:    _safe_double(item['a'], 0.5),
        bpm:             item['bpm'] != null
            ? (item['bpm'] as num).toDouble()
            : null,
        musical_key:     item['key'] as int?,
        source:          'packet',
        source_priority: 1,
        last_updated:    DateTime.now().millisecondsSinceEpoch,
      );
    }).whereType<AudioFeaturesModel>().toList();

    await _cache_dao.upsert_packet(features);
    debugPrint('Packet merge: ${features.length} features written');
  }

  // ── Atlas ─────────────────────────────────────────────────────────────────

  TasteEngineService get taste_engine => _taste_engine;
  List<AtlasTrailPoint> get atlas_trail => _taste_engine.trail;

  // ── Cache stats ───────────────────────────────────────────────────────────

  Future<({int total, int from_ab, int from_packet, int from_essentia})>
      get_cache_stats() async {
    final results = await Future.wait([
      _cache_dao.count_cached(),
      _cache_dao.count_by_source('acousticbrainz'),
      _cache_dao.count_by_source('packet'),
      _cache_dao.count_by_source('essentia'),
    ]);
    return (
      total:          results[0],
      from_ab:        results[1],
      from_packet:    results[2],
      from_essentia:  results[3],
    );
  }

  // ── Connectivity ──────────────────────────────────────────────────────────

  Future<bool> is_online() async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  // ── Helper ────────────────────────────────────────────────────────────────

  double _safe_double(dynamic v, double fallback) {
    if (v == null)   return fallback;
    if (v is double) return v.clamp(0.0, 1.0);
    if (v is int)    return v.toDouble().clamp(0.0, 1.0);
    if (v is String) return (double.tryParse(v) ?? fallback).clamp(0.0, 1.0);
    return fallback;
  }
}

// Riverpod provider
final discovery_repository_provider = Provider<DiscoveryRepository>(
  (ref) => DiscoveryRepository(),
);