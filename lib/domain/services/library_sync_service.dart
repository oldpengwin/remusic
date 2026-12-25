import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database_helper.dart';
import '../repositories/song_repository.dart';

/// Incremented whenever a background or foreground refresh now has new rows
/// for the current screens to read. It is intentionally just a signal; the
/// database remains the single source of truth.
final library_revision_provider = StateProvider<int>((ref) => 0);

/// Number of refreshes currently in flight. Two paths can sync at once (the
/// bootstrapper and Connect), so a boolean would let the first finisher clear
/// the loading state while the other is still working.
final library_sync_activity_provider = StateProvider<int>((ref) => 0);

/// Non-blocking library refresh used after the first frame.
///
/// The app starts from the cached stack immediately. A connected service is
/// refreshed in the background, and an offline device falls back to local
/// Apple Music downloads. Failure is logged and never replaces the cache with
/// an empty library.
class LibrarySyncService {
  LibrarySyncService(
    this._repository, {
    this.onBatch,
    this.onSyncing,
  });

  final SongRepository _repository;
  final void Function()? onBatch;
  final void Function(bool)? onSyncing;

  Future<void>? _inFlight;

  /// The bootstrapper and Connect can both ask for a refresh at launch. Share
  /// the one in-flight pass instead of downloading and writing the library
  /// twice; callers that arrive mid-pass simply await the same future.
  Future<void> refresh({bool force_full = false}) =>
      _inFlight ??=
          _refresh(force_full).whenComplete(() => _inFlight = null);

  Future<void> _refresh(bool force_full) async {
    try {
      final status = await _repository.refresh_connection_status();
      if (!status.spotify && !status.apple) return;

      final offlineSetting =
          (await DatabaseHelper.read_state(AppStateKeys.offline_mode)) == 'true';
      onSyncing?.call(true);
      try {
        await _repository.sync_library(
          offline_mode: offlineSetting,
          force_full: force_full,
          onBatch: onBatch,
        );
      } finally {
        onSyncing?.call(false);
      }
    } catch (error, stack) {
      debugPrint('[bootstrap] library refresh failed: $error\n$stack');
    }
  }
}

final library_sync_service_provider = Provider<LibrarySyncService>(
  (ref) {
    final repo = ref.read(song_repository_provider);
    return LibrarySyncService(
      repo,
      onBatch: () {
        ref.read(library_revision_provider.notifier).state++;
      },
      onSyncing: (syncing) {
        final provider = ref.read(library_sync_activity_provider.notifier);
        final next = provider.state + (syncing ? 1 : -1);
        provider.state = next < 0 ? 0 : next;
      },
    );
  },
);
