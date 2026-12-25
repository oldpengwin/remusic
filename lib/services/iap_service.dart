import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_wrappers.dart';

import '../data/secure/keychain_service.dart';
import '../data/local/database_helper.dart';
import 'iap_restore_coordinator.dart';

export 'iap_restore_coordinator.dart';

// In-App Purchase service — StoreKit 2 on iOS, Google Play Billing on Android.
//
// Product: com.remusic.music.unlimited
//   Type: Non-Consumable (one-time purchase, never expires)
//   Price: £5.99 (set in App Store Connect / Google Play Console)
//
// Flow:
//   1. App calls IapService.init() in main.dart
//   2. Purchase stream is subscribed — processes all states
//   3. User taps upgrade → purchase() called
//   4. On PURCHASED: mark premium in Keychain + SQLite, notify listeners
//   5. On RESTORED:  same as purchased
//   6. Pending purchases from previous sessions are processed on init
//
// Premium status is stored in BOTH Keychain and SQLite app_state:
//   - Keychain: survives app reinstall on iOS
//   - SQLite:   fast synchronous read on app startup
//
// The purchase stream must be listened to for the lifetime of the app.
// Disposing before the app closes will cause missed purchase events.

class IapService {
  IapService._();
  static final IapService instance = IapService._();

  static const String product_id = 'com.remusic.music.unlimited';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchase_sub;

  bool _is_premium        = false;
  bool _is_available      = false;
  ProductDetails? _product;

  // Multiple view models care about premium, purchase errors and cancellation.
  // Listeners let every owner stay in sync and let each owner remove only its
  // own callback instead of clobbering the others.
  final Set<void Function(bool)> _premium_listeners = {};
  final Set<void Function(String)> _error_listeners = {};
  final Set<void Function()> _cancel_listeners = {};
  final IapRestoreCoordinator _restore = IapRestoreCoordinator();

  void add_premium_listener(void Function(bool) listener) =>
      _premium_listeners.add(listener);

  void remove_premium_listener(void Function(bool) listener) =>
      _premium_listeners.remove(listener);

  void add_error_listener(void Function(String) listener) =>
      _error_listeners.add(listener);

  void remove_error_listener(void Function(String) listener) =>
      _error_listeners.remove(listener);

  void add_cancel_listener(void Function() listener) =>
      _cancel_listeners.add(listener);

  void remove_cancel_listener(void Function() listener) =>
      _cancel_listeners.remove(listener);

  void _notify_premium(bool value) {
    for (final listener in List.of(_premium_listeners)) {
      listener(value);
    }
  }

  void _notify_error(String message) {
    for (final listener in List.of(_error_listeners)) {
      listener(message);
    }
  }

  void _notify_cancelled() {
    for (final listener in List.of(_cancel_listeners)) {
      listener();
    }
  }

  // ── Init ──────────────────────────────────────────────────────────────────

  /// Cheap premium read for the launch critical path. Keychain normally
  /// survives a reinstall; SQLite is the local fallback. StoreKit remains in
  /// [init], which runs after the first frame.
  Future<void> load_cached_premium() async {
    final keychainPremium = await KeychainService.is_premium();
    final sqlitePremium =
        (await DatabaseHelper.read_state(AppStateKeys.is_premium)) == 'true';
    _is_premium = keychainPremium || sqlitePremium;
  }

  Future<void> init() async {
    await load_cached_premium();

    _is_available = await _iap.isAvailable();
    if (!_is_available) {
      debugPrint('IAP not available on this device');
      return;
    }

    // iOS: enable StoreKit 2 transaction observer
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final sk_addition = _iap
          .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
      await sk_addition.setDelegate(_IapStoreKitDelegate());
    }

    // Subscribe to purchase updates for the app lifetime
    _purchase_sub = _iap.purchaseStream.listen(
      _handle_purchase_updates,
      onError: (error) => debugPrint('IAP stream error: $error'),
    );

    // Load product details
    await _load_product();

    // Process any pending purchases from previous sessions
    await _iap.restorePurchases();
  }

  // ── Product loading ───────────────────────────────────────────────────────

  Future<void> _load_product() async {
    final response = await _iap.queryProductDetails({product_id});

    if (response.error != null) {
      debugPrint('IAP product query error: ${response.error}');
      return;
    }

    if (response.productDetails.isEmpty) {
      debugPrint('IAP: product $product_id not found — check App Store Connect');
      return;
    }

    _product = response.productDetails.first;
  }

  // ── Purchase ──────────────────────────────────────────────────────────────

  /// Initiates the purchase flow.
  /// Returns false if IAP is unavailable or product not loaded.
  Future<bool> purchase() async {
    if (!_is_available) {
      _notify_error('Purchases are not available on this device.');
      return false;
    }

    if (_product == null) {
      await _load_product();
      if (_product == null) {
        _notify_error('Unable to load product. Please try again.');
        return false;
      }
    }

    if (_is_premium) {
      // Already premium — treat as success.
      _notify_premium(true);
      return true;
    }

    try {
      final param = PurchaseParam(productDetails: _product!);
      return await _iap.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      _notify_error('Purchase failed. Please try again.');
      debugPrint('IAP purchase start error: ${e.runtimeType}');
      return false;
    }
  }

  /// Restores previous purchases and resolves when the stream reports one, or
  /// with a terminal store result. Bounded by [timeout].
  ///
  /// The completer is captured locally before `restorePurchases()` because the
  /// purchase stream can report a restored transaction while that future is
  /// still in flight.
  Future<IapRestoreResult> restore_and_resolve({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (!_is_available) return IapRestoreResult.unavailable;
    if (_is_premium) return IapRestoreResult.restored;

    return _restore.run(
      _iap.restorePurchases,
      timeout: timeout,
    );
  }

  // ── Purchase stream handler ───────────────────────────────────────────────

  void _handle_purchase_updates(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      _process_purchase(purchase);
    }
  }

  Future<void> _process_purchase(PurchaseDetails purchase) async {
    if (purchase.productID != product_id) return;

    switch (purchase.status) {
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        await _grant_premium(purchase);
        break;

      case PurchaseStatus.error:
        debugPrint('IAP purchase stream reported an error');
        _notify_error('The purchase didn’t complete. Please try again.');
        _finish_restore(IapRestoreResult.failed);
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
        break;

      case PurchaseStatus.canceled:
        _finish_restore(IapRestoreResult.failed);
        _notify_cancelled();
        // User cancelled — no action needed
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
        break;

      case PurchaseStatus.pending:
        // Ask-to-buy or payment processing — wait for next update
        break;
    }
  }

  Future<void> _grant_premium(PurchaseDetails purchase) async {
    // Verify the purchase is genuine before granting premium
    // In production: verify receipt server-side if possible
    // For local-only app: trust StoreKit's PURCHASED status
    final is_valid = purchase.status == PurchaseStatus.purchased ||
                     purchase.status == PurchaseStatus.restored;

    if (!is_valid) return;

    _is_premium = true;

    // Persist in both stores
    await Future.wait([
      KeychainService.set_premium(true),
      DatabaseHelper.write_state(AppStateKeys.is_premium, 'true'),
    ]);

    // Complete the transaction — required by StoreKit
    if (purchase.pendingCompletePurchase) {
      await _iap.completePurchase(purchase);
    }

    _finish_restore(IapRestoreResult.restored);
    _notify_premium(true);
    debugPrint('IAP: premium granted via ${purchase.status.name}');
  }

  void _finish_restore(IapRestoreResult result) => _restore.complete(result);

  // ── State accessors ───────────────────────────────────────────────────────

  bool get is_premium   => _is_premium;
  bool get is_available => _is_available;

  /// Formatted price string from the store (e.g. '£5.99').
  /// Falls back to '£5.99' if product not loaded.
  String get price_string => _product?.price ?? '£5.99';

  // ── Dispose ───────────────────────────────────────────────────────────────

  void dispose() {
    _purchase_sub?.cancel();
  }
}

// ── StoreKit delegate ─────────────────────────────────────────────────────────
// Handles iOS-specific StoreKit 2 callbacks.
// showPriceConsentIfNeeded is required for price increase consent on iOS 13.4+.

class _IapStoreKitDelegate implements SKPaymentQueueDelegateWrapper {
  @override
  bool shouldContinueTransaction(
    SKPaymentTransactionWrapper transaction,
    SKStorefrontWrapper storefront,
  ) => true;

  @override
  bool shouldShowPriceConsent() => false;
}