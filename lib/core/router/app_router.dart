import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/cleanser/cleanser_screen.dart';
import '../../features/connect/connect_screen.dart';
import '../../features/discover/discover_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/payment/payment_screen.dart';
import '../../features/privacy/privacy_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/stats/stats_screen.dart';
import '../../features/swipe/swipe_screen.dart';
import '../../features/you/you_screen.dart';
import '../../shared/widgets/main_shell.dart';

class AppRoutes {
  static const String onboarding = '/';
  static const String connect = '/connect';
  static const String shell = '/app';
  static const String swipe = '/app/swipe';
  static const String discover = '/app/discover';
  static const String you = '/app/you';
  static const String cleanser = '/cleanser';
  static const String stats = '/stats';
  static const String settings = '/settings';
  static const String payment = '/payment';
  static const String privacy = '/privacy';
}

/// Set by main before the router is first read. Returning users skip the
/// onboarding route entirely — including its loading screen — and land on the
/// Clear player, which starts the current song itself.
String remusic_initial_location = AppRoutes.onboarding;

/// The cold-launch destination from the same source of truth as onboarding:
/// a connected service or an existing library means the user is returning.
String launch_location_for({
  required bool spotify,
  required bool apple,
  required int libraryCount,
}) =>
    (spotify || apple || libraryCount > 0)
        ? AppRoutes.swipe
        : AppRoutes.onboarding;

final app_router = GoRouter(
  initialLocation: remusic_initial_location,
  debugLogDiagnostics: false,
  routes: [
    GoRoute(
      path: AppRoutes.onboarding,
      pageBuilder: (context, state) => _fade_page(const OnboardingScreen(), state),
    ),
    GoRoute(
      path: AppRoutes.connect,
      pageBuilder: (context, state) => _slide_page(
        ConnectScreen(
          autoStart: state.uri.queryParameters['from'] == 'onboarding',
        ),
        state,
      ),
    ),
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.swipe,
          pageBuilder: (context, state) =>
              _no_transition_page(const SwipeScreen(), state),
        ),
        GoRoute(
          path: AppRoutes.discover,
          pageBuilder: (context, state) =>
              _no_transition_page(const DiscoverScreen(), state),
        ),
        GoRoute(
          path: AppRoutes.you,
          pageBuilder: (context, state) =>
              _no_transition_page(const YouScreen(), state),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.cleanser,
      pageBuilder: (context, state) =>
          _slide_up_page(const CleanserScreen(), state),
    ),
    GoRoute(
      path: AppRoutes.stats,
      pageBuilder: (context, state) => _slide_page(const StatsScreen(), state),
    ),
    GoRoute(
      path: AppRoutes.settings,
      pageBuilder: (context, state) => _slide_page(const SettingsScreen(), state),
    ),
    GoRoute(
      path: AppRoutes.payment,
      pageBuilder: (context, state) =>
          _slide_up_page(const PaymentScreen(), state),
    ),
    GoRoute(
      path: AppRoutes.privacy,
      pageBuilder: (context, state) => _slide_page(const PrivacyScreen(), state),
    ),
  ],
);

CustomTransitionPage<void> _fade_page(Widget child, GoRouterState state) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondary, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      ),
    );

CustomTransitionPage<void> _slide_page(Widget child, GoRouterState state) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );

CustomTransitionPage<void> _slide_up_page(Widget child, GoRouterState state) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );

CustomTransitionPage<void> _no_transition_page(Widget child, GoRouterState state) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      transitionsBuilder: (_, __, ___, child) => child,
    );
