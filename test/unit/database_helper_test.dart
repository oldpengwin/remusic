import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/local/database_helper.dart';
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
}
