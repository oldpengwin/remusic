import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/local/database_helper.dart';
import 'package:remusic/data/local/decision_dao.dart';
import 'package:remusic/data/local/song_dao.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/domain/services/priority_sort_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SongModel _song(String id, {required int plays}) => SongModel(
      spotify_id: id,
      title: 'Title $id',
      artist: 'Artist',
      album: 'Album',
      days_saved: 100,
      play_count: plays,
      size_mb: 3,
      source_service: 'spotify',
      added_at_ts: 1700000000000,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.init();
  });

  test('a background refresh never re-appends a decided kept song', () async {
    await DatabaseHelper.clear_all();
    await SongDao().upsert_all([
      _song('kept-zero', plays: 0),
      _song('played-a', plays: 1),
      _song('played-b', plays: 2),
    ]);
    await DecisionDao().insert(
      DecisionModel.keep(spotify_id: 'kept-zero', session_number: 1),
    );

    final sort = PrioritySortService();
    await sort.init();
    expect(sort.current_song?.spotify_id, isNot('kept-zero'));
    final remainingBefore = sort.remaining;

    await sort.refresh_stack();

    expect(
      sort.remaining,
      remainingBefore,
      reason: 'the decided row behind the cursor must not be appended again',
    );
  });
}
