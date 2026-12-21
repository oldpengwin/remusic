import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_colors.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

/// App-wide dark preference. Main overrides this with the persisted value; the
/// default is dark because ReMusic is used under headphones at night.
final dark_mode_provider = StateProvider<bool>((ref) => true);

class RemusicApp extends ConsumerWidget {
  const RemusicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(dark_mode_provider);

    return MaterialApp.router(
      title: 'ReMusic',
      debugShowCheckedModeBanner: false,
      theme: build_light_theme(),
      darkTheme: build_dark_theme(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: app_router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.25,
            ),
          ),
          child: ColoredBox(
            color: AppColors.bg(context),
            child: child!,
          ),
        );
      },
    );
  }
}
