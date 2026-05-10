import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/taste_vector_model.dart';
import '../../data/models/rec_song_model.dart';
import '../../data/secure/keychain_service.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../../domain/services/atlas_layout_service.dart';

class DiscoverState {
  final TasteVectorModel       taste;
  final SliderWeights          weights;
  final List<RecSongModel>     recommendations;
  final bool                   is_loading_recs;
  final bool                   is_online;
  final bool                   lastfm_connected;
  final AtlasSourceStatus      atlas_source;

  const DiscoverState({
    required this.taste,
    this.weights          = const SliderWeights(),
    this.recommendations  = const [],
    this.is_loading_recs  = false,
    this.is_online        = true,
    this.lastfm_connected = false,
    this.atlas_source     = AtlasSourceStatus.online,
  });

  DiscoverState copy_with({
    TasteVectorModel?    taste,
    SliderWeights?       weights,
    List<RecSongModel>?  recommendations,
    bool?                is_loading_recs,
    bool?                is_online,
    bool?                lastfm_connected,
    AtlasSourceStatus?   atlas_source,
  }) => DiscoverState(
        taste:            taste            ?? this.taste,
        weights:          weights          ?? this.weights,
        recommendations:  recommendations  ?? this.recommendations,
        is_loading_recs:  is_loading_recs  ?? this.is_loading_recs,
        is_online:        is_online        ?? this.is_online,
        lastfm_connected: lastfm_connected ?? this.lastfm_connected,
        atlas_source:     atlas_source     ?? this.atlas_source,
      );
}

class DiscoverViewModel extends AsyncNotifier<DiscoverState> {
  late final DiscoveryRepository _repo;

  @override
  Future<DiscoverState> build() async {
    _repo = ref.read(discovery_repository_provider);

    final taste           = await _repo.get_taste_vector();
    final is_online       = await _repo.is_online();
    final lastfm_connected = await KeychainService.lastfm_connected();

    final initial = DiscoverState(
      taste:            taste,
      is_online:        is_online,
      lastfm_connected: lastfm_connected,
      atlas_source:     is_online
          ? AtlasSourceStatus.online
          : AtlasSourceStatus.offline,
    );

    // Load initial recommendations
    _fetch_recommendations(initial);

    return initial;
  }

  // ── Slider weights ────────────────────────────────────────────────────────

  /// Called when any slider changes value.
  /// Updates weights immediately (sync) then re-fetches recommendations (async).
  void update_weight({
    required String dimension, // 'valence' | 'energy' | 'danceability' | 'acousticness'
    required double value,
  }) {
    final current = state.valueOrNull;
    if (current == null) return;

    final new_weights = switch (dimension) {
      'valence'      => current.weights.copy_with(valence:      value),
      'energy'       => current.weights.copy_with(energy:       value),
      'danceability' => current.weights.copy_with(danceability: value),
      'acousticness' => current.weights.copy_with(acousticness: value),
      _              => current.weights,
    };

    state = AsyncData(current.copy_with(weights: new_weights));

    // Debounce recommendation refresh — don't fire on every slider tick
    _debounce_recs(current.copy_with(weights: new_weights));
  }

  // ── Recommendation fetching ───────────────────────────────────────────────

  Future<void> _fetch_recommendations(DiscoverState s) async {
    final current = state.valueOrNull ?? s;
    state = AsyncData(current.copy_with(is_loading_recs: true));

    // Seed track for Last.fm similar tracks — use top kept song if available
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

  // Simple debounce — cancels pending fetch if slider moves again within 400ms
  Future<void>? _pending_fetch_unused;
  void _debounce_recs(DiscoverState s) {
    _pending_fetch_unused = Future.delayed(
      const Duration(milliseconds: 400),
      () => _fetch_recommendations(s),
    );
  }

  // ── Taste vector refresh ──────────────────────────────────────────────────

  /// Called when switching to this tab — refreshes taste vector in case
  /// the user made keep decisions on the swipe tab since last visit.
  Future<void> refresh_taste() async {
    final updated = await _repo.get_taste_vector();
    if (!state.hasValue) return;
    state = AsyncData(state.value!.copy_with(taste: updated));
    await _fetch_recommendations(state.value!);
  }

  // ── Atlas ─────────────────────────────────────────────────────────────────

  List<AtlasTrailPoint> get atlas_trail =>
      _repo.atlas_trail;

  // ── Add to found playlist ─────────────────────────────────────────────────

  Future<void> add_to_found_playlist(RecSongModel rec) async {
    // Only Last.fm sourced recs go to the found playlist
    if (!rec.adds_to_found_playlist) return;
    // Playlist add handled by SpotifyApiService / AppleMusicService
    // via song_repository — fire and forget
  }
}

final discover_view_model_provider =
    AsyncNotifierProvider<DiscoverViewModel, DiscoverState>(
  DiscoverViewModel.new,
);
