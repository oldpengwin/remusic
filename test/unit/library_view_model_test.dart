import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/domain/repositories/song_repository.dart';
import 'package:remusic/features/library/library_view_model.dart';

class _FakeSongRepository extends SongRepository {
  @override
  Future<int> count_available() async => 3;

  @override
  Future<int> count_total() async => 4;

  @override
  Future<int> count_never_played() async => 2;

  @override
  Future<int> count_deleted() async => 1;

  @override
  Future<double> storage_saved() async => 10;

  @override
  Future<({bool spotify, bool apple, bool lastfm})>
      get_connection_status() async {
    throw StateError('keychain locked');
  }

  @override
  Future<List<({int year, int count})>> year_counts() async => const [];

  @override
  Future<List<SongModel>> stack_preview({int limit = 3}) async => const [];

  @override
  Future<List<SongModel>> recently_added({int limit = 8}) async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Library home still loads when the keychain flag read fails', () async {
    final container = ProviderContainer(
      overrides: [
        song_repository_provider.overrideWithValue(_FakeSongRepository()),
      ],
    );
    addTearDown(container.dispose);

    final state = await container.read(library_view_model_provider.future);

    expect(state.available, 3);
    expect(state.total, 4);
    expect(state.has_source, isFalse);
    expect(state.years, isEmpty);
  });
}
