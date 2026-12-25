import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/local/decision_dao.dart';
import 'package:remusic/data/local/song_dao.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/domain/services/priority_sort_service.dart';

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

class _FakeSongDao extends SongDao {
  _FakeSongDao(this.stack);

  final List<SongModel> stack;

  @override
  Future<List<SongModel>> fetch_swipe_stack() async => List.of(stack);
}

class _FakeDecisionDao extends DecisionDao {
  _FakeDecisionDao(this.decided);

  final Set<String> decided;

  @override
  Future<SessionState> load_session_state() async => SessionState();

  @override
  Future<Set<String>> decided_ids() async => decided;
}

void main() {
  test('a background refresh never re-appends a decided kept song', () async {
    final songs = [
      _song('kept-zero', plays: 0),
      _song('played-a', plays: 1),
      _song('played-b', plays: 2),
    ];
    final sort = PrioritySortService(
      song_dao: _FakeSongDao(songs),
      decision_dao: _FakeDecisionDao({'kept-zero'}),
    );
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
