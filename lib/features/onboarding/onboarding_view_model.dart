import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/secure/keychain_service.dart';

// Onboarding view model.
// Single responsibility: determine whether to show onboarding
// or skip straight to the main app on launch.
//
// Skip condition:
//   At least one service is connected (token exists in Keychain).
//   This means the user has previously completed the connect flow.
//
// The view model is AsyncNotifier so the splash/routing decision
// is async without blocking the UI thread.

class OnboardingViewModel extends AsyncNotifier<OnboardingState> {
  @override
  Future<OnboardingState> build() async {
    return _check_launch_destination();
  }

  Future<OnboardingState> _check_launch_destination() async {
    final results = await Future.wait([
      KeychainService.spotify_connected(),
      KeychainService.apple_music_connected(),
      KeychainService.is_premium(),
    ]);

    final spotify_connected = results[0];
    final apple_connected   = results[1];
    final is_premium        = results[2];
    final any_connected     = spotify_connected || apple_connected;

    return OnboardingState(
      should_skip:       any_connected,
      spotify_connected: spotify_connected,
      apple_connected:   apple_connected,
      is_premium:        is_premium,
    );
  }

  /// Called when the user taps "Get Started".
  /// Navigates to connect screen — router handles the push.
  void on_get_started() {
    // Navigation handled by the screen via GoRouter.
    // No state change needed here.
  }
}

class OnboardingState {
  final bool should_skip;        // true = go straight to swipe
  final bool spotify_connected;
  final bool apple_connected;
  final bool is_premium;

  const OnboardingState({
    this.should_skip       = false,
    this.spotify_connected = false,
    this.apple_connected   = false,
    this.is_premium        = false,
  });
}

final onboarding_view_model_provider =
    AsyncNotifierProvider<OnboardingViewModel, OnboardingState>(
  OnboardingViewModel.new,
);
