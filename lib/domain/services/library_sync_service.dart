import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database_helper.dart';
import '../repositories/song_repository.dart';

/// Incremented whenever a background or foreground refresh now has new rows
/// for the current screens to read. It is intentionally just a signal; the
/// database remains the single source of truth.
final library_revision_provider = StateProvider<int>((ref) => 0);

/// Non-blocking library refresh used after the first frame.
///
/// The app starts from the cached stack immediately. A connected service is
/// refreshed in the background, and an offline device falls back to local
/// Apple Music downloads. Failure is logged and never replaces the cache with
/// an empty library.
class LibrarySyncService {
  LibrarySyncService(this._repository);

  final SongRepository _repository;

  Future<void> refresh() async {
    try {
      final status = await _repository.refresh_connection_status();
      if (!status.spotify && !status.apple) return;

      final offlineSetting =
          (await DatabaseHelper.read_state(AppStateKeys.offline_mode)) == 'true';
      await _repository.sync_library(offline_mode: offlineSetting);
    } catch (error, stack) {
      debugPrint('[bootstrap] library refresh failed: $error\n$stack');
    }
  }
}

final library_sync_service_provider = Provider<LibrarySyncService>(
  (ref) => LibrarySyncService(ref.read(song_repository_provider)),
);
