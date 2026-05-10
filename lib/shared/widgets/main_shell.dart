import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../services/notification_service.dart';
import 'tab_bar_widget.dart';
import 'animated_bg.dart';

// Shell widget that wraps the tabbed section of the app (Clear + Discover).
// Provides:
//   - Animated background (shared across both tabs — no re-build on tab switch)
//   - Custom tab bar pinned to the bottom
//   - App lifecycle observer for notification scheduling
//
// The child is the active tab's screen, managed by GoRouter's ShellRoute.

class MainShell extends ConsumerStatefulWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {

  AppTab _active_tab = AppTab.clear;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ── App lifecycle ─────────────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // Schedule a reminder when app goes to background
        NotificationService.on_app_background(
          notifications_enabled: true, // read from settings provider in v2
        );
        break;
      case AppLifecycleState.resumed:
        // Cancel reminder when user returns to app
        NotificationService.on_app_foreground();
        break;
      default:
        break;
    }
  }

  // ── Tab navigation ────────────────────────────────────────────────────────

  void _on_tab_change(AppTab tab) {
    if (tab == _active_tab) return;
    setState(() => _active_tab = tab);

    switch (tab) {
      case AppTab.clear:
        context.go(AppRoutes.swipe);
        break;
      case AppTab.discover:
        context.go(AppRoutes.discover);
        break;
    }
  }

  // ── Route → tab sync ──────────────────────────────────────────────────────

  AppTab _tab_from_route(String location) {
    if (location.startsWith(AppRoutes.discover)) return AppTab.discover;
    return AppTab.clear;
  }

  @override
  Widget build(BuildContext context) {
    // Sync active tab with current route (handles back navigation)
    final location  = GoRouterState.of(context).uri.toString();
    final route_tab = _tab_from_route(location);
    if (route_tab != _active_tab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _active_tab = route_tab);
      });
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Animated background — behind everything
          const AnimatedBg(),

          // Active tab content
          widget.child,

          // Tab bar — pinned at the bottom
          Positioned(
            left:   0,
            right:  0,
            bottom: 0,
            child: RemusicTabBar(
              active_tab:    _active_tab,
              on_tab_change: _on_tab_change,
            ),
          ),
        ],
      ),
    );
  }
}