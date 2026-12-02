import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:orchard/main.dart' as app;

/// Plays Episode 1 long enough for an outside step to cut and restore
/// the network (airplane mode) during the open session.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('episode 1 stays open across a network cut', (tester) async {
    app.main();
    await _pumpFor(tester, const Duration(seconds: 3));

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset cache & logs'));
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.text('Episode 1'));

    final retry = find.text('Retry');
    for (var i = 0; i < 90; i++) {
      if (retry.evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 500));
    }
    // The network is restored from outside during this wait.
    await _pumpFor(tester, const Duration(seconds: 20));
    if (retry.evaluate().isNotEmpty) {
      await tester.tap(retry);
    }
    await _pumpFor(tester, const Duration(seconds: 20));

    expect(find.text('EP 1'), findsWidgets);
  });
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final steps = duration.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
