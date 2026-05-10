import 'package:sqflite/sqflite.dart';
import '../models/taste_vector_model.dart';
import 'database_helper.dart';

// Manages the single taste_vector row (id = 1, enforced by CHECK constraint).
// The row is seeded in DatabaseHelper._on_create and always exists.

class TasteVectorDao {
  Database get _db => DatabaseHelper.instance;

  // ── Read ─────────────────────────────────────────────────────────────────

  Future<TasteVectorModel> fetch() async {
    final rows = await _db.query(
      'taste_vector',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) {
      final initial = TasteVectorModel.initial();
      await save(initial);
      return initial;
    }
    return TasteVectorModel.from_map(rows.first);
  }

  // ── Write ────────────────────────────────────────────────────────────────

  Future<void> save(TasteVectorModel vector) async {
    await _db.insert(
      'taste_vector',
      vector.to_map(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<TasteVectorModel> apply_update({
    required Map<String, double> song_features,
  }) async {
    final current = await fetch();
    final updated = current.updated_with(song_features: song_features);
    await save(updated);
    return updated;
  }

  // ── Reset ────────────────────────────────────────────────────────────────

  Future<void> reset() async {
    await save(TasteVectorModel.initial());
  }
}