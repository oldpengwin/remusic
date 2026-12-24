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

  test('library overview queries years, recent rows and the preview', () async {
    await DatabaseHelper.clear_all();
    SongModel song(
      String id, {
      required int? addedAt,
      required int days,
    }) =>
        SongModel(
          spotify_id: id,
          title: id,
          artist: 'Artist',
          added_at_ts: addedAt,
          days_saved: days,
          play_count: 0,
          size_mb: 3,
        );

    await SongDao().upsert_all([
      song(
        'new',
        addedAt: DateTime(2026, 12, 1).millisecondsSinceEpoch,
        days: 30,
      ),
      song(
        'old',
        addedAt: DateTime(2020, 1, 1).millisecondsSinceEpoch,
        days: 2400,
      ),
      song('no-date', addedAt: null, days: 400),
    ]);

    final years = await SongDao().fetch_year_counts();
    final byYear = {for (final entry in years) entry.year: entry.count};
    expect(byYear[2026], 1);
    expect(byYear[2020], 1);
    expect(
      byYear[DateTime.now().subtract(const Duration(days: 400)).year],
      1,
    );

    final recent = await SongDao().fetch_recently_added(limit: 2);
    expect(recent.map((song) => song.spotify_id), ['new', 'no-date']);

    final preview = await SongDao().fetch_stack_preview(limit: 2);
    expect(preview, hasLength(2));
    expect(await SongDao().count_never_played(), 3);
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
