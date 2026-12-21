import 'dart:async';

enum IapRestoreResult { restored, unavailable, timedOut, failed }

extension IapRestoreResultMessage on IapRestoreResult {
  String get message {
    switch (this) {
      case IapRestoreResult.restored:
        return 'Your purchase is restored.';
      case IapRestoreResult.unavailable:
        return 'Purchases are not available on this device.';
      case IapRestoreResult.timedOut:
        return 'No previous purchase was found. If you expected one, check your connection and try again.';
      case IapRestoreResult.failed:
        return 'Restore failed. Please try again.';
    }
  }
}

/// Single-flight coordinator for the App Store / Play Store restore flow.
///
/// The store stream can report a restored transaction while the
/// `restorePurchases()` future is still awaiting. The coordinator captures its
/// completer locally, so that early event resolves the same restore instead of
/// clearing the field underneath the caller. Overlapping taps share one
/// in-flight restore.
class IapRestoreCoordinator {
  Future<IapRestoreResult>? _inFlight;
  Completer<IapRestoreResult>? _pending;

  bool get isRestoring => _inFlight != null;

  Future<IapRestoreResult> run(
    Future<void> Function() trigger, {
    Duration timeout = const Duration(seconds: 8),
  }) {
    final existing = _inFlight;
    if (existing != null) return existing;

    final future = _run(trigger, timeout);
    _inFlight = future;
    // The result future never throws; clearing the single-flight slot after
    // completion lets the next user tap start a fresh store query.
    future.whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
    return future;
  }

  Future<IapRestoreResult> _run(
    Future<void> Function() trigger,
    Duration timeout,
  ) async {
    final completer = Completer<IapRestoreResult>();
    _pending = completer;

    try {
      await trigger();
    } catch (_) {
      if (!completer.isCompleted) {
        if (identical(_pending, completer)) _pending = null;
        return IapRestoreResult.failed;
      }
    }

    return completer.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_pending, completer)) _pending = null;
        return IapRestoreResult.timedOut;
      },
    );
  }

  /// Called by the purchase stream or by a terminal store error/cancel.
  void complete(IapRestoreResult result) {
    final completer = _pending;
    _pending = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
  }
}
