import 'package:sqflite/sqflite.dart';
import '../models/decision_model.dart';
import 'database_helper.dart';

// All SQL touching the decisions table lives here.

class DecisionDao {
  Database get _db => DatabaseHelper.instance;

  // ── Insert ───────────────────────────────────────────────────────────────

  Future<int> insert(DecisionModel decision) async {
    return _db.insert(
      'decisions',
      decision.to_map(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // ── Counts ───────────────────────────────────────────────────────────────

  Future<int> count_total() async {
    final result = await _db.rawQuery('SELECT COUNT(*) as n FROM decisions');
    return result.first['n'] as int? ?? 0;
  }

  Future<int> count_by_action(DecisionAction action) async {
    final action_str = action == DecisionAction.delete ? 'delete' : 'keep';
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as n FROM decisions WHERE action = ?',
      [action_str],
    );
    return result.first['n'] as int? ?? 0;
  }

  /// Count decisions made within the last hour — used for fatigue detection.
  Future<int> count_last_hour() async {
    final one_hour_ago = DateTime.now()
        .subtract(const Duration(hours: 1))
        .millisecondsSinceEpoch;
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as n FROM decisions WHERE decided_at > ?',
      [one_hour_ago],
    );
    return result.first['n'] as int? ?? 0;
  }

  // ── Existence checks ─────────────────────────────────────────────────────

  /// Returns true if this song has ever been decided on.
  Future<bool> has_decision(String spotify_id) async {
    final rows = await _db.query(
      'decisions',
      columns:   ['id'],
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
      limit:     1,
    );
    return rows.isNotEmpty;
  }

  /// Returns the last decision for a song, or null.
  Future<DecisionModel?> last_decision_for(String spotify_id) async {
    final rows = await _db.query(
      'decisions',
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
      orderBy:   'decided_at DESC',
      limit:     1,
    );
    return rows.isNotEmpty ? DecisionModel.from_map(rows.first) : null;
  }

  // ── Stats for session restore on app launch ──────────────────────────────

  /// Loads persisted session stats from app_state table.
  /// Returns a SessionState populated from stored values.
  Future<SessionState> load_session_state() async {
    Future<int> read_int(String key) async {
      final val = await DatabaseHelper.read_state(key);
      return val != null ? int.tryParse(val) ?? 0 : 0;
    }

    Future<double> read_double(String key) async {
      final val = await DatabaseHelper.read_state(key);
      return val != null ? double.tryParse(val) ?? 0.0 : 0.0;
    }

    Future<bool> read_bool(String key) async {
      final val = await DatabaseHelper.read_state(key);
      return val == 'true';
    }

    return SessionState(
      total_decisions:   await read_int(AppStateKeys.total_decisions),
      deleted_count:     await read_int(AppStateKeys.deleted_count),
      kept_count:        await read_int(AppStateKeys.kept_count),
      protected_count:   await read_int(AppStateKeys.protected_count),
      storage_saved_mb:  await read_double(AppStateKeys.storage_saved_mb),
      is_premium:        await read_bool(AppStateKeys.is_premium),
      session_number:    await read_int(AppStateKeys.session_number),
      // session_decisions and hourly_decisions always reset on launch
      session_decisions: 0,
      hourly_decisions:  await count_last_hour(),
    );
  }

  /// Persists session state to app_state table after each decision.
  Future<void> save_session_state(SessionState state) async {
    final batch = _db.batch();
    void w(String k, String v) => batch.insert(
          'app_state',
          {'key': k, 'value': v},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
    w(AppStateKeys.total_decisions,  state.total_decisions.toString());
    w(AppStateKeys.deleted_count,    state.deleted_count.toString());
    w(AppStateKeys.kept_count,       state.kept_count.toString());
    w(AppStateKeys.protected_count,  state.protected_count.toString());
    w(AppStateKeys.storage_saved_mb, state.storage_saved_mb.toString());
    w(AppStateKeys.is_premium,       state.is_premium.toString());
    w(AppStateKeys.session_number,   state.session_number.toString());
    await batch.commit(noResult: true);
  }
}