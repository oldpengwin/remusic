import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/features/connect/connect_view_model.dart';

void main() {
  test('cached songs let the rider enter after a failed refresh', () {
    const state = ConnectState(
      apple_connected: true,
      sync_failed: true,
      cached_songs: 12,
    );
    expect(state.can_continue, isTrue);
  });

  test('a failed refresh with no cache still blocks', () {
    const state = ConnectState(
      apple_connected: true,
      sync_failed: true,
      cached_songs: 0,
    );
    expect(state.can_continue, isFalse);
  });

  test('syncing does not block when the saved stack is already there', () {
    const state = ConnectState(
      spotify_connected: true,
      syncing: true,
      cached_songs: 4,
    );
    expect(state.can_continue, isTrue);
  });

  test('a cache is enough to enter without a service', () {
    const state = ConnectState(cached_songs: 7);
    expect(state.can_continue, isTrue);
  });

  test('no source and no cache cannot continue', () {
    const state = ConnectState();
    expect(state.can_continue, isFalse);
  });
}
