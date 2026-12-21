import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/services/iap_restore_coordinator.dart';

void main() {
  test('an event during restorePurchases resolves the same restore', () async {
    final coordinator = IapRestoreCoordinator();

    final result = await coordinator.run(() async {
      coordinator.complete(IapRestoreResult.restored);
      // The store future resolves after the stream event; the old field-based
      // implementation wiped the completer here and threw on the next line.
      await Future<void>.delayed(Duration.zero);
    });

    expect(result, IapRestoreResult.restored);
  });

  test('overlapping restores share one store trigger', () async {
    final coordinator = IapRestoreCoordinator();
    final gate = Completer<void>();
    var starts = 0;

    final first = coordinator.run(() async {
      starts++;
      await gate.future;
    });
    final second = coordinator.run(() async {
      starts++;
    });

    expect(starts, 1);
    coordinator.complete(IapRestoreResult.restored);
    gate.complete();

    expect(await first, IapRestoreResult.restored);
    expect(await second, IapRestoreResult.restored);
    expect(starts, 1);
  });

  test('a silent store times out and can be retried', () async {
    final coordinator = IapRestoreCoordinator();

    final timeout = await coordinator.run(
      () async {},
      timeout: const Duration(milliseconds: 10),
    );
    expect(timeout, IapRestoreResult.timedOut);
    expect(coordinator.isRestoring, isFalse);

    final retry = await coordinator.run(() async {
      coordinator.complete(IapRestoreResult.restored);
    });
    expect(retry, IapRestoreResult.restored);
  });

  test('a failing trigger returns failed without left-over single-flight', () async {
    final coordinator = IapRestoreCoordinator();

    final failed = await coordinator.run(() async {
      throw StateError('store unavailable');
    });
    expect(failed, IapRestoreResult.failed);
    expect(coordinator.isRestoring, isFalse);

    final retry = await coordinator.run(() async {
      coordinator.complete(IapRestoreResult.restored);
    });
    expect(retry, IapRestoreResult.restored);
  });

  test('a late purchase event after the restore ended is ignored', () async {
    final coordinator = IapRestoreCoordinator();

    final result = await coordinator.run(() async {
      coordinator.complete(IapRestoreResult.restored);
    });
    expect(result, IapRestoreResult.restored);

    coordinator.complete(IapRestoreResult.failed);
    expect(coordinator.isRestoring, isFalse);
  });
}
