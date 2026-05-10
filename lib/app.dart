import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

final dark_mode_provider = StateProvider<bool>((ref) => false);

class RemusicApp extends ConsumerWidget {
  const RemusicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final is_dark = ref.watch(dark_mode_provider);

    return MaterialApp.router(
      title: 'ReMusic',
      debugShowCheckedModeBanner: false,
      theme:      build_light_theme(),
      darkTheme:  build_dark_theme(),
      themeMode:  is_dark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: app_router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: MediaQuery.textScalerOf(context).clamp(
            minScaleFactor: 0.8,
            maxScaleFactor: 1.3,
          ),
        ),
        child: child!,
      ),
    );
  }
}