import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';


class AdService {
  AdService._();
  static final AdService instance = AdService._();

  static String get _interstitial_id {
    if (kDebugMode) {
      return Platform.isIOS
          ? 'ca-app-pub-3940256099942544/4411468910'
          : 'ca-app-pub-3940256099942544/1033173712';
    }
    return Platform.isIOS
        ? 'ca-app-pub-4883312215486515/5607393971'
        : 'ca-app-pub-4883312215486515/8454942804';
  }

  InterstitialAd? _interstitial;
  bool _is_loading  = false;
  bool _is_premium  = false;

  void Function()? on_ad_dismissed;

  Future<void> init({required bool is_premium}) async {
    _is_premium = is_premium;
    await MobileAds.instance.initialize();
    if (_is_premium) return;
    await _load_interstitial();
  }

  void set_premium(bool value) {
    _is_premium = value;
    if (_is_premium) {
      _interstitial?.dispose();
      _interstitial = null;
    }
  }

  Future<void> _load_interstitial() async {
    if (_is_loading || _is_premium) return;
    _is_loading = true;

    await InterstitialAd.load(
      adUnitId:      _interstitial_id,
      request:       const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _is_loading   = false;
          _interstitial = ad;
          _interstitial!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitial = null;
              on_ad_dismissed?.call();
              _load_interstitial();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Ad failed to show: ${error.message}');
              ad.dispose();
              _interstitial = null;
              on_ad_dismissed?.call();
              _load_interstitial();
            },
          );
        },
        onAdFailedToLoad: (error) {
          _is_loading   = false;
          _interstitial = null;
          debugPrint('Interstitial ad failed to load: ${error.message}');
        },
      ),
    );
  }

  Future<bool> show_interstitial() async {
    if (_is_premium) return false;
    if (_interstitial == null) return false;
    await _interstitial!.show();
    return true;
  }

  bool get is_ready   => _interstitial != null && !_is_premium;
  bool get is_loading => _is_loading;

  void dispose() {
    _interstitial?.dispose();
    _interstitial = null;
  }
}
