import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/local/database_helper.dart';
import 'package:remusic/data/local/decision_dao.dart';
import 'package:remusic/data/local/song_dao.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/domain/services/priority_sort_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.init();
  });

  test('creates the schema and seeds a neutral taste vector', () async {
    final db = DatabaseHelper.instance;
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = tables.map((row) => row['name'] as String).toSet();
    expect(
      names,
      containsAll(<String>[
        'songs',
        'audio_features',
        'decisions',
        'taste_vector',
        'app_state',
      ]),
    );

    final taste = await db.query('taste_vector');
    expect(taste, hasLength(1));
    expect(taste.single['n_samples'], 0);
    expect((taste.single['valence'] as num).toDouble(), 0.6);
  });

  test('app state is written atomically and read back', () async {
    await DatabaseHelper.write_state(AppStateKeys.dark_mode, 'false');
    expect(await DatabaseHelper.read_state(AppStateKeys.dark_mode), 'false');
    await DatabaseHelper.write_state(AppStateKeys.dark_mode, 'true');
    expect(await DatabaseHelper.read_state(AppStateKeys.dark_mode), 'true');
    expect(await DatabaseHelper.read_state('never-written'), isNull);

    await DatabaseHelper.write_state('test.alpha', 'one');
    await DatabaseHelper.write_state('test.beta', 'two');
    expect(
      await DatabaseHelper.read_states([
        'test.alpha',
        'test.beta',
        'test.missing',
      ]),
      {'test.alpha': 'one', 'test.beta': 'two'},
    );
  });

  test('clear_all removes user rows but preserves the taste seed', () async {
    await DatabaseHelper.clear_all();
    final db = DatabaseHelper.instance;
    expect(await db.query('songs'), isEmpty);
    expect(await db.query('decisions'), isEmpty);
    expect(await DatabaseHelper.read_state(AppStateKeys.dark_mode), isNull);
    final taste = await db.query('taste_vector');
    expect(taste, hasLength(1));
    expect(taste.single['n_samples'], 0);
  });

  test('a background refresh updates the current song artwork', () async {
    await DatabaseHelper.clear_all();
    SongModel song({String? art}) => SongModel(
          spotify_id: 'current',
          title: 'Watching TV',
          artist: 'Artist',
          album_art_url: art,
          days_saved: 10,
          play_count: 0,
          size_mb: 3,
        );

    await SongDao().upsert_all([song()]);
    final service = PrioritySortService();
    await service.init();
    expect(service.current_song?.album_art_url, isNull);

    await SongDao().upsert_all([song(art: 'mpmedia://123')]);
    await service.refresh_stack();

    expect(service.current_song?.album_art_url, 'mpmedia://123');
    await DatabaseHelper.clear_all();
  });

  test('history mixes read played, dormant, recent, year and local rows',
      () async {
    await DatabaseHelper.clear_all();
    SongModel song(
      String id, {
      required int playCount,
      required int? lastPlayed,
      required int addedAt,
      bool kept = false,
      String? art,
      String source = 'spotify',
    }) =>
        SongModel(
          spotify_id: id,
          title: 'Title $id',
          artist: 'Artist $id',
          album: 'Album $id',
          album_art_url: art,
          added_at_ts: addedAt,
          days_saved: 10,
          play_count: playCount,
          last_played_ts: lastPlayed,
          size_mb: 3,
          is_kept: kept,
          source_service: source,
        );

    await SongDao().upsert_all([
      song('high',
          playCount: 9,
          lastPlayed: DateTime(2026, 12, 20).millisecondsSinceEpoch,
          addedAt: DateTime(2024, 6, 1).millisecondsSinceEpoch,
          kept: true),
      song('low',
          playCount: 2,
          lastPlayed: DateTime(2026, 12, 10).millisecondsSinceEpoch,
          addedAt: DateTime(2024, 7, 1).millisecondsSinceEpoch),
      song('unplayed',
          playCount: 0,
          lastPlayed: null,
          addedAt: DateTime(2020, 1, 1).millisecondsSinceEpoch),
      song('local',
          playCount: 0,
          lastPlayed: null,
          addedAt: DateTime(2024, 8, 1).millisecondsSinceEpoch,
          art: 'mpmedia://123',
          source: 'apple_music'),
      SongModel(
        spotify_id: 'local-merged',
        title: 'Title merged',
        artist: 'Artist merged',
        album: 'Album merged',
        album_art_url: 'https://example.test/cover.jpg',
        added_at_ts: DateTime(2024, 9, 1).millisecondsSinceEpoch,
        days_saved: 10,
        play_count: 0,
        source_service: 'apple_music',
        apple_music_id: 'musicKit-999',
        size_mb: 3,
      ),
    ]);

    final history = await SongDao().fetch_random_history();
    expect(history.map((s) => s.spotify_id).toSet(), {'high', 'low'});

    final top = await SongDao().fetch_top_played();
    expect(top.map((s) => s.spotify_id).toList(), ['high', 'low']);

    final recent = await SongDao().fetch_recent_played();
    expect(recent.first.spotify_id, 'high');

    final dormant = await SongDao().fetch_dormant_mix();
    expect(dormant.map((s) => s.spotify_id), contains('unplayed'));

    final fresh = await SongDao().fetch_fresh_mix();
    expect(fresh.first.spotify_id, 'local-merged');

    final kept = await SongDao().fetch_kept_mix();
    expect(kept.map((s) => s.spotify_id), ['high']);

    final years = await SongDao().fetch_mix_years();
    expect(years.first, 2024);
    final yearMix = await SongDao().fetch_year_mix(2024);
    expect(
      yearMix.map((s) => s.spotify_id).toSet(),
      {'high', 'low', 'local', 'local-merged'},
    );

    final local = await SongDao().fetch_local_apple_songs();
    expect(local.map((s) => s.spotify_id).toSet(), {'local', 'local-merged'});

    await DatabaseHelper.clear_all();
  });

  test('resume skips every already-decided song in one lookup', () async {
    await DatabaseHelper.clear_all();
    final songs = ['decided', 'open']
        .map(
          (id) => SongModel(
            spotify_id: id,
            title: id,
            artist: 'Artist',
            days_saved: 10,
            play_count: 0,
            size_mb: 3,
          ),
        )
        .toList();
    await SongDao().upsert_all(songs);
    await DecisionDao().insert(
      DecisionModel.delete(spotify_id: 'decided', session_number: 1),
    );

    final service = PrioritySortService();
    await service.init();

    expect(service.current_song?.spotify_id, 'open');
    await DatabaseHelper.clear_all();
  });
}
