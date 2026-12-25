import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static const String _db_name      = 'remusic.db';
  static const int    _db_version   = 3;  // bumped: songs table + isrc, apple_music_id, added_at_ts
  static const String _ab_asset     = 'assets/data/acoustic_brainz_subset.db';
  static const String _ab_db_name   = 'acoustic_brainz_subset.db';

  static Database? _db;

  static Future<void> init() async {
    _db = await _open();
  }

  static Future<void>? _acoustic_copy;

  /// Installs the shipped offline feature database on first use. Callers that
  /// need audio features await this; app launch does not, so the first frame is
  /// not held hostage by a 28MB asset write.
  static Future<void> ensure_acoustic_brainz() =>
      _acoustic_copy ??= _copy_acoustic_brainz();

  static Database get instance {
    assert(_db != null, 'DatabaseHelper.init() must be called before accessing instance.');
    return _db!;
  }

  static Future<Database> _open() async {
    final dir  = await getDatabasesPath();
    final path = join(dir, _db_name);
    return openDatabase(
      path,
      version:  _db_version,
      onCreate: _on_create,
      onUpgrade:_on_upgrade,
      onOpen:   _on_open,
    );
  }

  static Future<void> _on_create(Database db, int version) async {
    final batch = db.batch();
    _create_songs_table(batch);
    _create_audio_features_table(batch);
    _create_decisions_table(batch);
    _create_taste_vector_table(batch);
    _create_app_state_table(batch);
    await batch.commit(noResult: true);

    await db.insert('taste_vector', {
      'id':           1,
      'valence':      0.6,
      'energy':       0.45,
      'danceability': 0.55,
      'acousticness': 0.70,
      'n_samples':    0,
      'updated_at':   DateTime.now().millisecondsSinceEpoch,
    });
  }

  static Future<void> _on_upgrade(Database db, int old, int new_v) async {
    // v1 → v2: expanded audio_features schema
    if (old < 2) {
      await db.execute('DROP TABLE IF EXISTS audio_features');
      final batch = db.batch();
      _create_audio_features_table(batch);
      await batch.commit(noResult: true);
    }
    // v2 → v3: added isrc, apple_music_id, added_at_ts to songs
    if (old < 3) {
      await db.execute('ALTER TABLE songs ADD COLUMN isrc TEXT');
      await db.execute('ALTER TABLE songs ADD COLUMN apple_music_id TEXT');
      await db.execute('ALTER TABLE songs ADD COLUMN added_at_ts INTEGER');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_songs_isrc ON songs (isrc)',
      );
    }
  }

  static Future<void> _on_open(Database db) async {
    // Do not run `PRAGMA journal_mode=WAL` through execute(): it returns a
    // result row, and sqflite_darwin reports that as
    // `DatabaseException(Code=0 "not an error")` during open. The database is
    // single-connection, so the default rollback journal is sufficient.
    await db.execute('PRAGMA foreign_keys=ON;');
  }

  // ── Table definitions ────────────────────────────────────────────────────

  static void _create_songs_table(Batch b) {
    b.execute('''
      CREATE TABLE IF NOT EXISTS songs (
        spotify_id       TEXT    PRIMARY KEY,
        title            TEXT    NOT NULL,
        artist           TEXT    NOT NULL,
        album            TEXT,
        album_art_url    TEXT,
        duration_ms      INTEGER,
        preview_url      TEXT,
        days_saved       INTEGER NOT NULL DEFAULT 0,
        play_count       INTEGER NOT NULL DEFAULT 0,
        last_played_ts   INTEGER,
        size_mb          REAL    NOT NULL DEFAULT 0,
        nostalgia_count  INTEGER NOT NULL DEFAULT 0,
        protected_until  INTEGER,
        is_deleted       INTEGER NOT NULL DEFAULT 0,
        is_kept          INTEGER NOT NULL DEFAULT 0,
        source_service   TEXT    NOT NULL DEFAULT 'spotify',
        isrc             TEXT,
        apple_music_id   TEXT,
        added_at_ts      INTEGER
      )
    ''');
    b.execute('''
      CREATE INDEX IF NOT EXISTS idx_songs_priority
      ON songs (is_deleted, protected_until, play_count, days_saved)
    ''');
    b.execute('''
      CREATE INDEX IF NOT EXISTS idx_songs_isrc
      ON songs (isrc)
    ''');
  }

  static void _create_audio_features_table(Batch b) {
    b.execute('''
      CREATE TABLE IF NOT EXISTS audio_features (
        spotify_id              TEXT    PRIMARY KEY,

        -- Core taste vector (0–1)
        valence                 REAL    NOT NULL DEFAULT 0.5,
        energy                  REAL    NOT NULL DEFAULT 0.5,
        danceability            REAL    NOT NULL DEFAULT 0.5,
        acousticness            REAL    NOT NULL DEFAULT 0.5,

        -- Extended mood features (0–1)
        mood_relaxed            REAL    NOT NULL DEFAULT 0.5,
        mood_sad                REAL    NOT NULL DEFAULT 0.5,
        mood_electronic         REAL    NOT NULL DEFAULT 0.5,
        mood_aggressive         REAL    NOT NULL DEFAULT 0.5,
        mood_party              REAL    NOT NULL DEFAULT 0.5,
        timbre_bright           REAL    NOT NULL DEFAULT 0.5,
        tonal                   REAL    NOT NULL DEFAULT 0.5,
        instrumentalness        REAL    NOT NULL DEFAULT 0.5,

        -- Genre classifiers (top class + probability)
        genre_dortmund          TEXT,
        genre_dortmund_prob     REAL,
        genre_electronic        TEXT,
        genre_electronic_prob   REAL,
        genre_rosamerica        TEXT,
        genre_rosamerica_prob   REAL,
        genre_tzanetakis        TEXT,
        genre_tzanetakis_prob   REAL,

        -- Rhythm / mood cluster
        rhythm_style            TEXT,
        rhythm_style_prob       REAL,
        mirex_cluster           INTEGER,
        mirex_cluster_prob      REAL,

        -- Low-level (populated by Essentia on-device)
        bpm                     REAL,
        musical_key             INTEGER,

        -- Source tracking
        source                  TEXT    NOT NULL DEFAULT 'acousticbrainz',
        source_priority         INTEGER NOT NULL DEFAULT 0,
        last_updated            INTEGER NOT NULL
      )
    ''');
    b.execute('''
      CREATE INDEX IF NOT EXISTS idx_af_genre
      ON audio_features (genre_dortmund)
    ''');
    b.execute('''
      CREATE INDEX IF NOT EXISTS idx_af_mirex
      ON audio_features (mirex_cluster)
    ''');
  }

  static void _create_decisions_table(Batch b) {
    b.execute('''
      CREATE TABLE IF NOT EXISTS decisions (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        spotify_id      TEXT    NOT NULL,
        action          TEXT    NOT NULL,
        decided_at      INTEGER NOT NULL,
        session_number  INTEGER NOT NULL DEFAULT 0
      )
    ''');
    b.execute('''
      CREATE INDEX IF NOT EXISTS idx_decisions_spotify
      ON decisions (spotify_id)
    ''');
    b.execute('''
      CREATE INDEX IF NOT EXISTS idx_decisions_action
      ON decisions (action, decided_at)
    ''');
  }

  static void _create_taste_vector_table(Batch b) {
    b.execute('''
      CREATE TABLE IF NOT EXISTS taste_vector (
        id           INTEGER PRIMARY KEY CHECK (id = 1),
        valence      REAL    NOT NULL DEFAULT 0.6,
        energy       REAL    NOT NULL DEFAULT 0.45,
        danceability REAL    NOT NULL DEFAULT 0.55,
        acousticness REAL    NOT NULL DEFAULT 0.70,
        n_samples    INTEGER NOT NULL DEFAULT 0,
        updated_at   INTEGER NOT NULL
      )
    ''');
  }

  static void _create_app_state_table(Batch b) {
    b.execute('''
      CREATE TABLE IF NOT EXISTS app_state (
        key   TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
  }

  // ── AcousticBrainz asset copy ────────────────────────────────────────────

  static Future<void> _copy_acoustic_brainz() async {
    final dir  = await getDatabasesPath();
    final path = join(dir, _ab_db_name);
    if (await File(path).exists()) return;

    try {
      final bytes = await rootBundle.load(_ab_asset);
      await File(path).writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        flush: true,
      );
    } catch (e) {
      debugPrint('AcousticBrainz asset copy skipped: $e');
    }
  }

  static Future<Database?> open_acoustic_brainz() async {
    await ensure_acoustic_brainz();
    final dir  = await getDatabasesPath();
    final path = join(dir, _ab_db_name);
    if (!await File(path).exists()) return null;
    return openDatabase(path, readOnly: true);
  }

  // ── Utility ──────────────────────────────────────────────────────────────

  static Future<void> clear_all() async {
    final db    = instance;
    final batch = db.batch();
    batch.delete('songs');
    batch.delete('audio_features');
    batch.delete('decisions');
    batch.delete('app_state');
    batch.update('taste_vector', {
      'valence':      0.6,
      'energy':       0.45,
      'danceability': 0.55,
      'acousticness': 0.70,
      'n_samples':    0,
      'updated_at':   DateTime.now().millisecondsSinceEpoch,
    }, where: 'id = 1');
    await batch.commit(noResult: true);
  }

  static Future<String?> read_state(String key) async {
    final rows = await instance.query(
      'app_state',
      where:     'key = ?',
      whereArgs: [key],
      limit:     1,
    );
    return rows.isNotEmpty ? rows.first['value'] as String? : null;
  }

  /// Read several app-state keys in one query. The session restore used to
  /// issue seven sequential round trips before the first card could render.
  static Future<Map<String, String>> read_states(Iterable<String> keys) async {
    final list = keys.toList();
    if (list.isEmpty) return const <String, String>{};
    final placeholders = List.filled(list.length, '?').join(',');
    final rows = await instance.query(
      'app_state',
      columns:   ['key', 'value'],
      where:     'key IN ($placeholders)',
      whereArgs: list,
    );
    return <String, String>{
      for (final row in rows)
        row['key'] as String: row['value'] as String,
    };
  }

  static Future<void> write_state(String key, String value) async {
    await instance.insert(
      'app_state',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

// App state keys
class AppStateKeys {
  AppStateKeys._();
  static const String total_decisions   = 'total_decisions';
  static const String deleted_count     = 'deleted_count';
  static const String kept_count        = 'kept_count';
  static const String protected_count   = 'protected_count';
  static const String storage_saved_mb  = 'storage_saved_mb';
  static const String is_premium        = 'is_premium';
  static const String dark_mode         = 'dark_mode';
  static const String notifications_on  = 'notifications_on';
  static const String vibration_on      = 'vibration_on';
  static const String autoplay_on       = 'autoplay_on';
  static const String offline_mode      = 'offline_mode';
  static const String att_status        = 'att_status';
  static const String spotify_connected = 'spotify_connected';
  static const String apple_connected   = 'apple_connected';
  static const String lastfm_connected  = 'lastfm_connected';
  static const String session_number    = 'session_number';
  static const String last_full_sync    = 'last_full_sync';
}