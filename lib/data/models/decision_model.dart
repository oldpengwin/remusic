// Records every keep/delete action the user makes.
// Used for stats, progress tracking, and ensuring deleted songs
// are excluded from future discovery recommendations.

import '../../core/utils/priority_formula.dart';

enum DecisionAction { delete, keep }

class DecisionModel {
  final int?           id;             // null before insert, set by SQLite autoincrement
  final String         spotify_id;
  final DecisionAction action;
  final int            decided_at;     // unix ms
  final int            session_number; // which session (resets after cleanser)

  const DecisionModel({
    this.id,
    required this.spotify_id,
    required this.action,
    required this.decided_at,
    required this.session_number,
  });

  // ── Convenience constructors ─────────────────────────────────────────────

  factory DecisionModel.delete({
    required String spotify_id,
    required int    session_number,
  }) => DecisionModel(
        spotify_id:      spotify_id,
        action:          DecisionAction.delete,
        decided_at:      DateTime.now().millisecondsSinceEpoch,
        session_number:  session_number,
      );

  factory DecisionModel.keep({
    required String spotify_id,
    required int    session_number,
  }) => DecisionModel(
        spotify_id:      spotify_id,
        action:          DecisionAction.keep,
        decided_at:      DateTime.now().millisecondsSinceEpoch,
        session_number:  session_number,
      );

  // ── Computed ─────────────────────────────────────────────────────────────

  bool get is_delete => action == DecisionAction.delete;
  bool get is_keep   => action == DecisionAction.keep;

  DateTime get decided_at_dt =>
      DateTime.fromMillisecondsSinceEpoch(decided_at);

  // ── Serialisation ────────────────────────────────────────────────────────

  factory DecisionModel.from_map(Map<String, dynamic> map) => DecisionModel(
        id:             map['id']             as int?,
        spotify_id:     map['spotify_id']     as String,
        action:         map['action'] == 'delete'
                            ? DecisionAction.delete
                            : DecisionAction.keep,
        decided_at:     map['decided_at']     as int,
        session_number: map['session_number'] as int? ?? 0,
      );

  Map<String, dynamic> to_map() => {
        if (id != null) 'id': id,
        'spotify_id':     spotify_id,
        'action':         action == DecisionAction.delete ? 'delete' : 'keep',
        'decided_at':     decided_at,
        'session_number': session_number,
      };

  @override
  String toString() =>
      'DecisionModel($spotify_id, ${action.name}, session=$session_number)';
}

// ─────────────────────────────────────────────────────────────────────────────
// Session state — in-memory only, not persisted.
// Tracks current session decisions to trigger cleanser every 10 songs
// and show the hourly fatigue warning at 90 songs.
// ─────────────────────────────────────────────────────────────────────────────

class SessionState {
  int total_decisions;     // lifetime across all sessions
  int session_decisions;   // resets to 0 after each cleanser
  int session_number;      // increments each time cleanser completes
  int hourly_decisions;    // resets each hour, triggers fatigue warning at 90
  int deleted_count;       // lifetime
  int kept_count;          // lifetime
  int protected_count;     // lifetime
  double storage_saved_mb; // lifetime, sum of deleted song sizes
  bool is_premium;

  SessionState({
    this.total_decisions    = 0,
    this.session_decisions  = 0,
    this.session_number     = 0,
    this.hourly_decisions   = 0,
    this.deleted_count      = 0,
    this.kept_count         = 0,
    this.protected_count    = 0,
    this.storage_saved_mb   = 0,
    this.is_premium         = false,
  });

  /// Songs remaining until next cleanser trigger.
  int get songs_until_cleanser {
    final remaining = 10 - (session_decisions % 10);
    return remaining == 0 ? 10 : remaining;
  }

  /// Percentage of library cleaned (deleted / total decisions).
  int get cleaned_pct =>
      total_decisions > 0
          ? ((deleted_count / total_decisions) * 100).round()
          : 0;

  /// Formatted storage saved string.
  String get storage_display {
    if (storage_saved_mb >= 1000) {
      return '${(storage_saved_mb / 1000).toStringAsFixed(1)} GB';
    }
    return '${storage_saved_mb.round()} MB';
  }

  /// Whether the free tier limit has been reached.
  bool get free_tier_exhausted =>
      !PriorityFormula.can_decide(total_decisions: total_decisions, premium: is_premium);

  /// Whether hourly fatigue warning should show.
  bool get fatigue_warning => hourly_decisions >= 90;

  SessionState copy_with({
    int?    total_decisions,
    int?    session_decisions,
    int?    session_number,
    int?    hourly_decisions,
    int?    deleted_count,
    int?    kept_count,
    int?    protected_count,
    double? storage_saved_mb,
    bool?   is_premium,
  }) => SessionState(
        total_decisions:   total_decisions   ?? this.total_decisions,
        session_decisions: session_decisions ?? this.session_decisions,
        session_number:    session_number    ?? this.session_number,
        hourly_decisions:  hourly_decisions  ?? this.hourly_decisions,
        deleted_count:     deleted_count     ?? this.deleted_count,
        kept_count:        kept_count        ?? this.kept_count,
        protected_count:   protected_count   ?? this.protected_count,
        storage_saved_mb:  storage_saved_mb  ?? this.storage_saved_mb,
        is_premium:        is_premium        ?? this.is_premium,
      );
}