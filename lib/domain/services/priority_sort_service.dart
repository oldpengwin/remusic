import '../../data/local/song_dao.dart';
import '../../data/local/decision_dao.dart';
import '../../data/models/song_model.dart';
import '../../data/models/decision_model.dart';
import '../../core/utils/priority_formula.dart';

// Orchestrates building and maintaining the swipe stack.
//
// Responsibilities:
//   1. Fetch raw song list from SongDao
//   2. Apply priority sort (zero-play randomised first, then by score)
//   3. Filter out deleted and currently protected songs
//   4. Persist decisions and update song state after each swipe
//   5. Restore session state on app relaunch
//
// The swipe stack is kept in memory as a List<SongModel>.
// The current index advances forward — songs are never removed mid-session
// to avoid index drift. Deleted/kept state is written to SQLite immediately
// on each decision so it survives crashes.

class PrioritySortService {
  PrioritySortService({
    SongDao?    song_dao,
    DecisionDao?decision_dao,
  })  : _song_dao     = song_dao     ?? SongDao(),
        _decision_dao = decision_dao ?? DecisionDao();

  final SongDao     _song_dao;
  final DecisionDao _decision_dao;

  List<SongModel> _stack        = [];
  int             _current_idx  = 0;
  SessionState    _session      = SessionState();

  // ── Init ──────────────────────────────────────────────────────────────────

  /// Loads and sorts the full swipe stack from SQLite.
  /// Restores persisted session state (total decisions, deleted count, etc.).
  /// Call once when the swipe screen is first shown.
  Future<void> init() async {
    // Restore state, build the stack and load decided ids together. They are
    // independent reads; waiting for each in turn added three DB round trips
    // before the first sleeve could paint.
    final sessionFuture = _decision_dao.load_session_state();
    final stackFuture = _song_dao.fetch_swipe_stack();
    final decidedFuture = _decision_dao.decided_ids();

    _session = await sessionFuture;
    _stack = await stackFuture;
    final decided = await decidedFuture;
    final index = _stack.indexWhere(
      (song) => !decided.contains(song.spotify_id),
    );
    _current_idx = index < 0 ? _stack.length : index;
  }

  /// Refreshes the stack without resetting session state.
  /// Called after library sync completes in the background.
  Future<void> refresh_stack() async {
    final new_stack = await _song_dao.fetch_swipe_stack();
    // Splice new songs into the stack after the current position so an
    // in-progress session is not interrupted. Reuse the refreshed row for the
    // current card too: a sync can now supply its artwork, play count or
    // added_at, and the rider must see that without relaunching.
    if (_current_idx < _stack.length) {
      final remaining = _stack.sublist(_current_idx);
      final refreshed = <String, SongModel>{
        for (final song in new_stack) song.spotify_id: song,
      };
      final merged_remaining = remaining
          .map((song) => refreshed[song.spotify_id] ?? song)
          .toList();
      // O(1) membership. The old `remaining.any` made every background sync
      // O(library²), and it also re-appended already-decided kept songs that
      // were sitting behind the current card. Only genuinely new ids belong
      // after the remaining stack.
      final existingIds = <String>{
        for (final song in _stack) song.spotify_id,
      };
      final new_songs = new_stack
          .where((s) => !existingIds.contains(s.spotify_id))
          .toList();
      _stack = [
        ..._stack.sublist(0, _current_idx),
        ...merged_remaining,
        ...new_songs,
      ];
    } else {
      _stack = new_stack;
      _current_idx = 0;
    }
  }

  // ── Current card ─────────────────────────────────────────────────────────

  /// The song currently shown on the swipe card.
  /// Returns null if the stack is empty or exhausted.
  SongModel? get current_song {
    if (_stack.isEmpty || _current_idx >= _stack.length) return null;
    return _stack[_current_idx];
  }

  /// True if there are no more songs to review.
  bool get is_exhausted => _current_idx >= _stack.length;

  /// Remaining songs in the current stack.
  int get remaining => (_stack.length - _current_idx).clamp(0, _stack.length);

  // ── Decision processing ───────────────────────────────────────────────────

  /// Processes a delete decision.
  /// Returns the updated SessionState.
  Future<SessionState> process_delete(SongModel song) async {
    // 1. Write decision record
    await _decision_dao.insert(
      DecisionModel.delete(
        spotify_id:     song.spotify_id,
        session_number: _session.session_number,
      ),
    );

    // 2. Mark deleted in songs table
    await _song_dao.mark_deleted(song.spotify_id);

    // 3. Update session state
    _session = _session.copy_with(
      total_decisions:  _session.total_decisions  + 1,
      session_decisions:_session.session_decisions + 1,
      hourly_decisions: _session.hourly_decisions  + 1,
      deleted_count:    _session.deleted_count     + 1,
      storage_saved_mb: _session.storage_saved_mb  + song.size_mb,
    );

    // 4. Persist session state
    await _decision_dao.save_session_state(_session);

    // 5. Advance index
    _current_idx++;

    return _session;
  }

  /// Processes a keep decision.
  /// Returns the updated SessionState and new nostalgia count.
  Future<({SessionState session, int nostalgia_count, bool just_protected})>
      process_keep(SongModel song) async {
    // 1. Write decision record
    await _decision_dao.insert(
      DecisionModel.keep(
        spotify_id:     song.spotify_id,
        session_number: _session.session_number,
      ),
    );

    // 2. Increment nostalgia counter — may set protected_until
    final new_nostalgia = await _song_dao.increment_nostalgia(song.spotify_id);
    final just_protected = new_nostalgia >= 5 && song.nostalgia_count < 5;

    // 3. Update session state
    _session = _session.copy_with(
      total_decisions:  _session.total_decisions   + 1,
      session_decisions:_session.session_decisions  + 1,
      hourly_decisions: _session.hourly_decisions   + 1,
      kept_count:       _session.kept_count         + 1,
      protected_count:  just_protected
          ? _session.protected_count + 1
          : _session.protected_count,
    );

    // 4. Persist
    await _decision_dao.save_session_state(_session);

    // 5. Advance index
    _current_idx++;

    return (
      session:          _session,
      nostalgia_count:  new_nostalgia,
      just_protected:   just_protected,
    );
  }

  // ── Session management ────────────────────────────────────────────────────

  /// Called when the cleanser completes — resets session decision counter.
  Future<void> complete_cleanser() async {
    _session = _session.copy_with(
      session_decisions: 0,
      session_number:    _session.session_number + 1,
    );
    await _decision_dao.save_session_state(_session);
  }

  /// Called when premium is unlocked — updates session state.
  void grant_premium() {
    _session = _session.copy_with(is_premium: true);
  }

  // ── State accessors ───────────────────────────────────────────────────────

  SessionState get session => _session;

  /// Whether the cleanser should trigger after this decision.
  bool get should_trigger_cleanser =>
      _session.session_decisions > 0 &&
      _session.session_decisions % 10 == 0;

  /// Whether the free tier paywall should trigger.
  bool get should_trigger_paywall => !PriorityFormula.can_decide(
        total_decisions: _session.total_decisions,
        premium: _session.is_premium,
      );

  /// Whether the hourly fatigue warning should show.
  bool get should_warn_fatigue => _session.fatigue_warning;

  // ── Peek ahead ───────────────────────────────────────────────────────────

  /// Returns the next N songs in the stack for pre-loading album art.
  List<SongModel> peek_ahead({int n = 3}) {
    final start = _current_idx + 1;
    final end   = (start + n).clamp(0, _stack.length);
    if (start >= _stack.length) return [];
    return _stack.sublist(start, end);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

}
