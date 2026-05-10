import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/decision_repository.dart';
import '../../domain/repositories/song_repository.dart';
import '../../services/iap_service.dart';
import '../../core/utils/priority_formula.dart';

class PaymentState {
  final int     total_decisions;
  final int     deleted_count;
  final int     protected_count;
  final double  storage_saved_mb;
  final bool    is_premium;
  final bool    is_purchasing;
  final bool    is_restoring;
  final String? error;
  final String  price_string;

  const PaymentState({
    this.total_decisions  = 0,
    this.deleted_count    = 0,
    this.protected_count  = 0,
    this.storage_saved_mb = 0,
    this.is_premium       = false,
    this.is_purchasing    = false,
    this.is_restoring     = false,
    this.error,
    this.price_string     = '£5.99',
  });

  int get cleaned_pct =>
      PriorityFormula.cleaned_pct(deleted_count, total_decisions);

  String get storage_display =>
      PriorityFormula.format_storage(storage_saved_mb);

  PaymentState copy_with({
    int?    total_decisions,
    int?    deleted_count,
    int?    protected_count,
    double? storage_saved_mb,
    bool?   is_premium,
    bool?   is_purchasing,
    bool?   is_restoring,
    String? error,
    String? price_string,
    bool    clear_error = false,
  }) => PaymentState(
        total_decisions:  total_decisions  ?? this.total_decisions,
        deleted_count:    deleted_count    ?? this.deleted_count,
        protected_count:  protected_count  ?? this.protected_count,
        storage_saved_mb: storage_saved_mb ?? this.storage_saved_mb,
        is_premium:       is_premium       ?? this.is_premium,
        is_purchasing:    is_purchasing    ?? this.is_purchasing,
        is_restoring:     is_restoring     ?? this.is_restoring,
        error:            clear_error ? null : (error ?? this.error),
        price_string:     price_string     ?? this.price_string,
      );
}

class PaymentViewModel extends AsyncNotifier<PaymentState> {
  late final DecisionRepository _decision_repo;
  late final SongRepository     _song_repo;

  @override
  Future<PaymentState> build() async {
    _decision_repo = ref.read(decision_repository_provider);
    _song_repo     = ref.read(song_repository_provider);
    return _load();
  }

  Future<PaymentState> _load() async {
    final results = await Future.wait([
      _decision_repo.count_total(),
      _decision_repo.count_deleted(),
      _song_repo.count_protected(),
      _song_repo.storage_saved(),
    ]);

    return PaymentState(
      total_decisions:  results[0] as int,
      deleted_count:    results[1] as int,
      protected_count:  results[2] as int,
      storage_saved_mb: results[3] as double,
      is_premium:       IapService.instance.is_premium,
      price_string:     IapService.instance.price_string,
    );
  }

  // ── Purchase ──────────────────────────────────────────────────────────────

  Future<void> purchase() async {
    _update((s) => s.copy_with(is_purchasing: true, clear_error: true));

    IapService.instance.on_premium_changed = (value) {
      _update((s) => s.copy_with(
        is_premium:    value,
        is_purchasing: false,
      ));
    };

    IapService.instance.on_purchase_error = (msg) {
      _update((s) => s.copy_with(
        is_purchasing: false,
        error:         msg,
      ));
    };

    final started = await IapService.instance.purchase();
    if (!started) {
      _update((s) => s.copy_with(
        is_purchasing: false,
        error: 'Unable to start purchase. Please try again.',
      ));
    }
  }

  // ── Restore ───────────────────────────────────────────────────────────────

  Future<void> restore() async {
    _update((s) => s.copy_with(is_restoring: true, clear_error: true));

    IapService.instance.on_premium_changed = (value) {
      _update((s) => s.copy_with(
        is_premium:   value,
        is_restoring: false,
      ));
    };

    IapService.instance.on_restore_empty = () {
      _update((s) => s.copy_with(
        is_restoring: false,
        error:        AppStrings_iap_no_restore,
      ));
    };

    await IapService.instance.restore();

    // Timeout fallback — if StoreKit never fires a callback within 10s
    await Future.delayed(const Duration(seconds: 10));
    final current = state.valueOrNull;
    if (current != null && current.is_restoring) {
      _update((s) => s.copy_with(
        is_restoring: false,
        error:        'Restore timed out. Please try again.',
      ));
    }
  }

  // ── Error handling ────────────────────────────────────────────────────────

  void clear_error() => _update((s) => s.copy_with(clear_error: true));

  // ── Helper ────────────────────────────────────────────────────────────────

  void _update(PaymentState Function(PaymentState) fn) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(fn(current));
  }
}

// String constant pulled out to avoid importing AppStrings into a non-UI file
const String AppStrings_iap_no_restore =
    'No previous purchases found for this Apple ID.';

final payment_view_model_provider =
    AsyncNotifierProvider<PaymentViewModel, PaymentState>(
  PaymentViewModel.new,
);
