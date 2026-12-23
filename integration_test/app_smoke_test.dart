import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:remusic/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the iOS build launches and renders', (tester) async {
    app.main();
    await tester.pump();
    await tester.pump(const Duration(seconds: 12));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
