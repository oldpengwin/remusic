import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/decision_dao.dart';
import '../../data/models/decision_model.dart';
import '../../core/utils/dormancy_formula.dart';

// Single source of truth for decision data and session state.
// Wraps DecisionDao and exposes a clean interface to view models.
// No business logic here — just data access orchestration.

class DecisionRepository {
  DecisionRepository({DecisionDao? decision_dao})
      : _dao = decision_dao ?? DecisionDao();

  final DecisionDao _dao;

  // ── Write ─────────────────────────────────────────────────────────────────

  Future<void> record_delete({
    required String spotify_id,
    required int    session_number,
  }) => _dao.insert(
        DecisionModel.delete(
          spotify_id:     spotify_id,
          session_number: session_number,
        ),
      );

  Future<void> record_keep({
    required String spotify_id,
    required int    session_number,
  }) => _dao.insert(
        DecisionModel.keep(
          spotify_id:     spotify_id,
          session_number: session_number,
        ),
      );

  // ── Session state ─────────────────────────────────────────────────────────

  /// Loads persisted session state from SQLite app_state table.
  /// Called once on SwipeScreen init to restore totals across app restarts.
  Future<SessionState> load_session_state() =>
      _dao.load_session_state();

  /// Persists the current session state to SQLite.
  /// Called after every decision so totals survive crashes.
  Future<void> save_session_state(SessionState state) =>
      _dao.save_session_state(state);

  // ── Read ──────────────────────────────────────────────────────────────────

  Future<int>  count_total()          => _dao.count_total();
  Future<int>  count_deleted()        => _dao.count_by_action(DecisionAction.delete);
  Future<int>  count_kept()           => _dao.count_by_action(DecisionAction.keep);
  Future<int>  count_last_hour()      => _dao.count_last_hour();
  Future<bool> has_decision(String id)=> _dao.has_decision(id);

  Future<DecisionModel?> last_decision(String spotify_id) =>
      _dao.last_decision_for(spotify_id);

  // ── Stats snapshot ────────────────────────────────────────────────────────

  /// Returns a complete stats snapshot in a single async call.
  /// Used by StatsScreen to populate all stat cards at once.
  Future<StatsSnapshot> get_stats_snapshot() async {
    final results = await Future.wait([
      count_total(),
      count_deleted(),
      count_kept(),
    ]);
    return StatsSnapshot(
      total:   results[0],
      deleted: results[1],
      kept:    results[2],
    );
  }
}

// ── Stats snapshot ─────────────────────────────────────────────────────────

class StatsSnapshot {
  final int total;
  final int deleted;
  final int kept;

  const StatsSnapshot({
    required this.total,
    required this.deleted,
    required this.kept,
  });

  int get cleaned_pct =>
      total > 0 ? ((deleted / total) * 100).round().clamp(0, 100) : 0;

  int get decisions_remaining => (DormancyFormula.freeLimit - total)
      .clamp(0, DormancyFormula.freeLimit);

  double get free_tier_progress =>
      (total / DormancyFormula.freeLimit).clamp(0.0, 1.0);
}

// Riverpod provider
final decision_repository_provider = Provider<DecisionRepository>(
  (ref) => DecisionRepository(),
);