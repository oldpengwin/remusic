import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/domain/repositories/song_repository.dart';

void main() {
  const minute = 60 * 1000;
  const now = 1800000000000;

  test('the first ever refresh runs the full library walk', () {
    expect(
      SongRepository.should_run_full_sync(last_full_ts: null, now_ms: now),
      isTrue,
    );
  });

  test('a fresh full sync is skipped inside the cooldown', () {
    expect(
      SongRepository.should_run_full_sync(
        last_full_ts: now - 14 * minute,
        now_ms: now,
      ),
      isFalse,
    );
  });

  test('the full walk runs again after the cooldown', () {
    expect(
      SongRepository.should_run_full_sync(
        last_full_ts: now - 15 * minute,
        now_ms: now,
      ),
      isTrue,
    );
  });

  test('an explicit reconnect or retry forces the full walk', () {
    expect(
      SongRepository.should_run_full_sync(
        last_full_ts: now - minute,
        now_ms: now,
        force: true,
      ),
      isTrue,
    );
  });
}
