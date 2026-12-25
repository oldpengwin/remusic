import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/features/connect/widgets/service_button.dart';

void main() {
  testWidgets('a disconnected service says Connect and is tappable',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: build_dark_theme(),
        home: Scaffold(
          body: ServiceButton(
            icon: const Icon(Icons.apple_rounded),
            name: 'Apple Music',
            subtitle: 'Not connected',
            connected: false,
            on_tap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Connect'), findsOneWidget);
    await tester.tap(find.text('Connect'));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
