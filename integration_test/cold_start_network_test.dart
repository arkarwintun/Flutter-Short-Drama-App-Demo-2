import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:orchard/main.dart' as app;

/// Drives Episode 1 long enough to log FIRST_FRAME and PLAYHEAD_30S
/// while an external throttle (Reqable) is already applied.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('episode 1 cold start through the current network', (
    tester,
  ) async {
    app.main();
    await _pumpFor(tester, const Duration(seconds: 3));

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset cache & logs'));
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.text('Episode 1'));
    // Play past the 30s playhead mark. Mux segments are ~10s.
    await _pumpFor(tester, const Duration(seconds: 50));

    expect(find.text('EP 1'), findsWidgets);
  });
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final steps = duration.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
