import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/router/app_router.dart';
import '../../services/notification_service.dart';
import 'remusic_backdrop.dart';
import 'tab_bar_widget.dart';

/// The tabbed shell: one ambient field, one floating dock, and the active tab's
/// route as the only child rebuilt by the router.
class MainShell extends ConsumerStatefulWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  AppTab _active_tab = AppTab.library;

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        NotificationService.on_app_background(
          notifications_enabled: NotificationService.enabled,
        );
      case AppLifecycleState.resumed:
        NotificationService.on_app_foreground();
      default:
        break;
    }
  }

  void _on_tab_change(AppTab tab) {
    if (tab == _active_tab) return;
    setState(() => _active_tab = tab);
    switch (tab) {
      case AppTab.library:
        context.go(AppRoutes.library);
      case AppTab.clear:
        context.go(AppRoutes.swipe);
      case AppTab.discover:
        context.go(AppRoutes.discover);
      case AppTab.you:
        context.go(AppRoutes.you);
    }
  }

  AppTab _tab_from_route(String location) {
    if (location.startsWith(AppRoutes.library)) return AppTab.library;
    if (location.startsWith(AppRoutes.swipe)) return AppTab.clear;
    if (location.startsWith(AppRoutes.discover)) return AppTab.discover;
    if (location.startsWith(AppRoutes.you)) return AppTab.you;
    return AppTab.library;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final routeTab = _tab_from_route(location);
    if (routeTab != _active_tab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _active_tab = routeTab);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const ReMusicBackdrop(),
          widget.child,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: RemusicTabBar(
              active_tab: _active_tab,
              on_tab_change: _on_tab_change,
            ),
          ),
        ],
      ),
    );
  }
}
