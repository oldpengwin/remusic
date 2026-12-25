import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/data/remote/lastfm_api_service.dart';
import 'package:remusic/features/connect/connect_view_model.dart';
import 'package:remusic/features/connect/widgets/lastfm_setup_flow.dart';

class _FakeConnect extends ConnectViewModel {
  _FakeConnect(this.result);

  final LastfmVerification result;

  @override
  ConnectState build() => const ConnectState();

  @override
  Future<LastfmVerification> save_lastfm_connection({
    required String api_key,
    required String username,
  }) async =>
      result;

  @override
  Future<void> refresh_connections() async {}
}

Future<void> _pump(WidgetTester tester, LastfmVerification result) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        connect_view_model_provider.overrideWith(() => _FakeConnect(result)),
      ],
      child: MaterialApp(
        theme: build_dark_theme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: LastfmSetupFlow(initial_step: 2),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('a verified key and username are displayed before linking ends',
      (tester) async {
    const result = LastfmVerification(
      key_valid: true,
      username_valid: true,
      username: 'frost',
      message: 'Verified @frost.',
    );
    await _pump(tester, result);

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'frost');
    await tester.enterText(fields.at(1), 'a' * 32);
    await tester.tap(find.text('Verify & Link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('Username verified: @frost'), findsOneWidget);
    expect(find.textContaining('Last.fm is linked'), findsOneWidget);
  });

  testWidgets('a rejected key stays on the entry step with the reason',
      (tester) async {
    const result = LastfmVerification(
      key_valid: false,
      username_valid: false,
      message: 'Last.fm rejected this API key.',
    );
    await _pump(tester, result);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'frost');
    await tester.enterText(fields.at(1), 'a' * 32);
    await tester.tap(find.text('Verify & Link'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Last.fm rejected this API key.'), findsWidgets);
    expect(find.text('Verify & Link'), findsOneWidget);
    expect(find.textContaining('Username verified:'), findsNothing);
  });
}
