import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/domain/repositories/song_repository.dart';
import 'package:remusic/features/onboarding/onboarding_view_model.dart';

class _FakeSongRepository extends SongRepository {
  _FakeSongRepository({
    required this.status,
    required this.available,
  });

  final ({bool spotify, bool apple, bool lastfm}) status;
  final int available;

  @override
  Future<({bool spotify, bool apple, bool lastfm})>
      refresh_connection_status() async => status;

  @override
  Future<int> count_available() async => available;
}

Future<OnboardingState> _launch(
  _FakeSongRepository repository,
) async {
  final container = ProviderContainer(
    overrides: [song_repository_provider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container.read(onboarding_view_model_provider.future);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('a saved local stack opens the app without any service', () async {
    final state = await _launch(
      _FakeSongRepository(
        status: (spotify: false, apple: false, lastfm: false),
        available: 5,
      ),
    );
    expect(state.should_skip, isTrue);
  });

  test('no service and no saved songs stays on onboarding', () async {
    final state = await _launch(
      _FakeSongRepository(
        status: (spotify: false, apple: false, lastfm: false),
        available: 0,
      ),
    );
    expect(state.should_skip, isFalse);
  });

  test('an already authorised Apple Music source is enough to start', () async {
    final state = await _launch(
      _FakeSongRepository(
        status: (spotify: false, apple: true, lastfm: false),
        available: 0,
      ),
    );
    expect(state.should_skip, isTrue);
  });
}
