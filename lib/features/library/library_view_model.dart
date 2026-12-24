import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/song_model.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/services/library_sync_service.dart';

/// Everything the Library home needs, in one read of the local database.
///
/// The numbers are deliberately derived from the same rows Clear uses. The
/// home can therefore be trusted as a summary of the library rather than a
/// second, drifting set of statistics.
class LibraryState {
  final int available;
  final int total;
  final int never_played;
  final int deleted;
  final double storage_saved_mb;
  final bool has_source;
  final List<({int year, int count})> years;
  final List<SongModel> today;
  final List<SongModel> recently_added;

  const LibraryState({
    required this.available,
    required this.total,
    required this.never_played,
    required this.deleted,
    required this.storage_saved_mb,
    required this.has_source,
    required this.years,
    required this.today,
    required this.recently_added,
  });

  bool get is_empty => total == 0;
  bool get is_caught_up => total > 0 && available == 0;
}

class LibraryViewModel extends AsyncNotifier<LibraryState> {
  @override
  Future<LibraryState> build() async {
    // Any background refresh invalidates this overview, so the Years, Today
    // collage and counters follow the database without a relaunch.
    ref.watch(library_revision_provider);
    final repository = ref.read(song_repository_provider);

    final values = await Future.wait([
      repository.count_available(),
      repository.count_total(),
      repository.count_never_played(),
      repository.count_deleted(),
      repository.storage_saved(),
      _safe_sources(repository),
      repository.year_counts(),
      repository.stack_preview(limit: 4),
      repository.recently_added(limit: 8),
    ]);

    final sources = values[5] as ({bool spotify, bool apple, bool lastfm});
    // Keychain trouble must not take the whole saved library offline. The
    // source flag only decides which empty-state action is offered.
    return LibraryState(
      available: values[0] as int,
      total: values[1] as int,
      never_played: values[2] as int,
      deleted: values[3] as int,
      storage_saved_mb: values[4] as double,
      has_source: sources.spotify || sources.apple,
      years: values[6] as List<({int year, int count})>,
      today: values[7] as List<SongModel>,
      recently_added: values[8] as List<SongModel>,
    );
  }

  Future<({bool spotify, bool apple, bool lastfm})> _safe_sources(
    SongRepository repository,
  ) async {
    try {
      return await repository.get_connection_status();
    } catch (error) {
      debugPrint('[library] source flag read failed: ${error.runtimeType}');
      return (spotify: false, apple: false, lastfm: false);
    }
  }

  /// Pull-to-refresh and the explicit sync path share the same service the
  /// bootstrapper uses. A failed remote refresh keeps the cached rows.
  Future<void> refresh() async {
    final revision = ref.read(library_revision_provider.notifier);
    final refreshing = ref.read(library_refreshing_provider.notifier);
    refreshing.state = true;
    try {
      await ref.read(library_sync_service_provider).refresh();
      revision.state++;
    } finally {
      refreshing.state = false;
    }
  }
}

final library_view_model_provider =
    AsyncNotifierProvider<LibraryViewModel, LibraryState>(
  LibraryViewModel.new,
);

/// True only while an explicit refresh is in flight, so the Library header can
/// stop offering a second tap and can say what it is doing.
final library_refreshing_provider = StateProvider<bool>((ref) => false);
