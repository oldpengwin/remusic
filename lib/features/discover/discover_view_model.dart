import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/taste_vector_model.dart';
import '../../data/models/rec_song_model.dart';
import '../../data/models/history_mix_model.dart';
import '../../data/secure/keychain_service.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/services/atlas_layout_service.dart';

class DiscoverState {
  final TasteVectorModel       taste;
  final SliderWeights          weights;
  final List<RecSongModel>     recommendations;
  final List<HistoryMix>       mixes;
  final bool                   is_loading_recs;
  final bool                   is_online;
  final bool                   lastfm_connected;
  final AtlasSourceStatus      atlas_source;

  const DiscoverState({
    required this.taste,
    this.weights          = const SliderWeights(),
    this.recommendations  = const [],
    this.mixes            = const [],
    this.is_loading_recs  = false,
    this.is_online        = true,
    this.lastfm_connected = false,
    this.atlas_source     = AtlasSourceStatus.online,
  });

  DiscoverState copy_with({
    TasteVectorModel?    taste,
    SliderWeights?       weights,
    List<RecSongModel>?  recommendations,
    List<HistoryMix>?    mixes,
    bool?                is_loading_recs,
    bool?                is_online,
    bool?                lastfm_connected,
    AtlasSourceStatus?   atlas_source,
  }) => DiscoverState(
        taste:            taste            ?? this.taste,
        weights:          weights          ?? this.weights,
        recommendations:  recommendations  ?? this.recommendations,
        mixes:            mixes            ?? this.mixes,
        is_loading_recs:  is_loading_recs  ?? this.is_loading_recs,
        is_online:        is_online        ?? this.is_online,
        lastfm_connected: lastfm_connected ?? this.lastfm_connected,
        atlas_source:     atlas_source     ?? this.atlas_source,
      );
}

class DiscoverViewModel extends AsyncNotifier<DiscoverState> {
  late final DiscoveryRepository _repo;
  late final SongRepository      _song_repo;

  // Real Timer-based debounce — cancels in-flight timer on each slider tick
  // so we fire exactly one fetch 400ms after the user stops moving sliders.
  Timer? _debounce_timer;

  @override
  Future<DiscoverState> build() async {
    _repo      = ref.read(discovery_repository_provider);
    _song_repo = ref.read(song_repository_provider);

    final taste            = await _repo.get_taste_vector();
    final is_connected     = await _repo.is_online();
    final lastfm_connected = await KeychainService.lastfm_connected();

    final initial = DiscoverState(
      taste:            taste,
      is_online:        is_connected,
      lastfm_connected: lastfm_connected,
      mixes:            await _history_mixes(),
      atlas_source:     is_connected
          ? AtlasSourceStatus.online
          : AtlasSourceStatus.offline,
    );

    // Pre-fetch recommendations on tab open
    _fetch_recommendations(initial);

    // Pre-warm atlas artist cache in background — TTL-gated, safe to call repeatedly
    AtlasLayoutService.instance.warm_artist_cache();


    ref.onDispose(() => _debounce_timer?.cancel());

    return initial;
  }

  Future<List<HistoryMix>> _history_mixes() async {
    try {
      return await _song_repo.history_mixes();
    } catch (error, stack) {
      debugPrint('[mixes] generation failed: $error\n$stack');
      return const [];
    }
  }

  /// Regenerates the generated mixes, reshuffling History Shuffle. The Clear
  /// screen's decisions are independent; listening history is the source here.
  Future<void> refresh_mixes() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final mixes = await _history_mixes();
    if (!state.hasValue) return;
    state = AsyncData(state.value!.copy_with(mixes: mixes));
  }

  // ── Slider weights ────────────────────────────────────────────────────────

  void update_weight({required String dimension, required double value}) {
    final current = state.valueOrNull;
    if (current == null) return;

    final new_weights = switch (dimension) {
      'valence'      => current.weights.copy_with(valence:      value),
      'energy'       => current.weights.copy_with(energy:       value),
      'danceability' => current.weights.copy_with(danceability: value),
      'acousticness' => current.weights.copy_with(acousticness: value),
      _              => current.weights,
    };

    // Update weights immediately so the atlas warps in real time
    state = AsyncData(current.copy_with(weights: new_weights));

    // Debounce recommendation refresh — cancel any pending timer first
    _debounce_timer?.cancel();
    _debounce_timer = Timer(
      const Duration(milliseconds: 400),
      () => _fetch_recommendations(state.valueOrNull ?? current),
    );
  }

  // ── Recommendation fetching ───────────────────────────────────────────────

  Future<void> _fetch_recommendations(DiscoverState s) async {
    final current = state.valueOrNull ?? s;
    state = AsyncData(current.copy_with(is_loading_recs: true));

    // Use top-scored existing rec as Last.fm seed if available
    String? seed_track;
    String? seed_artist;
    if (s.recommendations.isNotEmpty) {
      seed_track  = s.recommendations.first.title;
      seed_artist = s.recommendations.first.artist;
    }

    final recs = await _repo.get_recommendations(
      taste:            s.taste,
      weights:          s.weights,
      lastfm_connected: s.lastfm_connected,
      seed_track_name:  seed_track,
      seed_artist_name: seed_artist,
    );

    if (!state.hasValue) return;
    state = AsyncData(state.value!.copy_with(
      recommendations: recs,
      is_loading_recs: false,
    ));
  }

  // ── Taste vector refresh ──────────────────────────────────────────────────

  /// Called when the user navigates to this tab.
  /// Refreshes taste vector in case keeps happened on the swipe tab.
  /// Also invalidates the atlas artist cache so node sizes update.
  Future<void> refresh_taste() async {
    final updated = await _repo.get_taste_vector();
    if (!state.hasValue) return;

    // Invalidate artist cache — play counts may have changed
    AtlasLayoutService.instance.invalidate_artist_cache();

    state = AsyncData(state.value!.copy_with(taste: updated));
    await _fetch_recommendations(state.value!);
  }

  // ── Atlas ─────────────────────────────────────────────────────────────────

  List<AtlasTrailPoint> get atlas_trail => _repo.atlas_trail;

  // ── Add to found playlist ─────────────────────────────────────────────────

  /// Adds a discovered recommendation to the user's "found using ReMusic"
  /// playlist on their connected music service. Fire and forget — the user
  /// doesn't need to wait for this; UI updates optimistically.
  Future<void> add_to_found_playlist(RecSongModel rec) async {
    if (!rec.adds_to_found_playlist) return;
    // Route to correct service based on what the user has connected
    await _song_repo.add_to_found_playlist(rec.id);
  }
}

final discover_view_model_provider =
    AsyncNotifierProvider<DiscoverViewModel, DiscoverState>(
  DiscoverViewModel.new,
);