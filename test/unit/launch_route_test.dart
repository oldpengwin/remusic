import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/router/app_router.dart';

void main() {
  test('a returning connection goes straight to Clear', () {
    expect(
      launch_location_for(spotify: true, apple: false, libraryCount: 0),
      AppRoutes.swipe,
    );
    expect(
      launch_location_for(spotify: false, apple: true, libraryCount: 0),
      AppRoutes.swipe,
    );
  });

  test('a cached library also skips onboarding', () {
    expect(
      launch_location_for(spotify: false, apple: false, libraryCount: 4),
      AppRoutes.swipe,
    );
  });

  test('a genuinely fresh install starts at onboarding', () {
    expect(
      launch_location_for(spotify: false, apple: false, libraryCount: 0),
      AppRoutes.onboarding,
    );
  });
}
