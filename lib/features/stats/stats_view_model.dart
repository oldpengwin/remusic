import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/decision_repository.dart';
import '../../domain/repositories/song_repository.dart';
import '../../services/iap_service.dart';
import '../../core/utils/dormancy_formula.dart';
import '../../core/utils/priority_formula.dart';

class StatsState {
  final int     total_decisions;
  final int     deleted_count;
  final int     kept_count;
  final int     protected_count;
  final double  storage_saved_mb;
  final bool    is_premium;
  final List<AchievementItem> achievements;

  const StatsState({
    this.total_decisions  = 0,
    this.deleted_count    = 0,
    this.kept_count       = 0,
    this.protected_count  = 0,
    this.storage_saved_mb = 0,
    this.is_premium       = false,
    this.achievements     = const [],
  });

  int get cleaned_pct =>
      PriorityFormula.cleaned_pct(deleted_count, total_decisions);

  String get storage_display =>
      PriorityFormula.format_storage(storage_saved_mb);

  double get free_tier_progress =>
      PriorityFormula.free_tier_progress(total_decisions);

  int get free_tier_remaining =>
      PriorityFormula.free_tier_remaining(total_decisions);

  bool get show_upgrade_cta =>
      !PriorityFormula.can_decide(total_decisions: total_decisions, premium: is_premium);

  StatsState copy_with({
    int?    total_decisions,
    int?    deleted_count,
    int?    kept_count,
    int?    protected_count,
    double? storage_saved_mb,
    bool?   is_premium,
    List<AchievementItem>? achievements,
  }) => StatsState(
        total_decisions:  total_decisions  ?? this.total_decisions,
        deleted_count:    deleted_count    ?? this.deleted_count,
        kept_count:       kept_count       ?? this.kept_count,
        protected_count:  protected_count  ?? this.protected_count,
        storage_saved_mb: storage_saved_mb ?? this.storage_saved_mb,
        is_premium:       is_premium       ?? this.is_premium,
        achievements:     achievements     ?? this.achievements,
      );
}

class AchievementItem {
  final String   icon_name;  // maps to IconData in the screen
  final String   name;
  final String   description;

  const AchievementItem({
    required this.icon_name,
    required this.name,
    required this.description,
  });
}

class StatsViewModel extends AsyncNotifier<StatsState> {
  late final DecisionRepository _decision_repo;
  late final SongRepository     _song_repo;

  @override
  Future<StatsState> build() async {
    _decision_repo = ref.read(decision_repository_provider);
    _song_repo     = ref.read(song_repository_provider);
    return _load();
  }

  Future<StatsState> _load() async {
    final results = await Future.wait([
      _decision_repo.count_total(),
      _decision_repo.count_deleted(),
      _decision_repo.count_kept(),
      _song_repo.count_protected(),
      _song_repo.storage_saved(),
    ]);

    final total     = results[0] as int;
    final deleted   = results[1] as int;
    final kept      = results[2] as int;
    final protected = results[3] as int;
    final storage   = results[4] as double;
    final is_premium = IapService.instance.is_premium;

    final achievements = _compute_achievements(
      total:   total,
      deleted: deleted,
      cleaned_pct: PriorityFormula.cleaned_pct(deleted, total),
    );

    return StatsState(
      total_decisions:  total,
      deleted_count:    deleted,
      kept_count:       kept,
      protected_count:  protected,
      storage_saved_mb: storage,
      is_premium:       is_premium,
      achievements:     achievements,
    );
  }

  // ── Refresh ───────────────────────────────────────────────────────────────

  /// Re-loads all stats from SQLite. Called when the screen becomes visible.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await _load());
  }

  // ── Achievements ──────────────────────────────────────────────────────────

  List<AchievementItem> _compute_achievements({
    required int total,
    required int deleted,
    required int cleaned_pct,
  }) {
    final list = <AchievementItem>[];

    if (total >= 100) {
      list.add(const AchievementItem(
        icon_name:   'music_note',
        name:        'Century Club',
        description: 'Made 100 decisions',
      ));
    }
    if (deleted >= 50) {
      list.add(const AchievementItem(
        icon_name:   'delete',
        name:        'Declutter Master',
        description: 'Deleted 50+ songs',
      ));
    }
    if (cleaned_pct >= 50) {
      list.add(const AchievementItem(
        icon_name:   'star',
        name:        'Fresh Start',
        description: 'Cleared half of reviewed songs',
      ));
    }
    if (total >= DormancyFormula.freeLimit) {
      list.add(AchievementItem(
        icon_name:   'trophy',
        name:        'Committed',
        description: 'Reached ${DormancyFormula.freeLimit} decisions',
      ));
    }

    return list;
  }
}

final stats_view_model_provider =
    AsyncNotifierProvider<StatsViewModel, StatsState>(
  StatsViewModel.new,
);
