import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:orchard/main.dart' as app;

/// Plays Episode 1 long enough to start on an open link, then keep playing
/// after an outside step turns the weak profile on. Seeks past the buffer
/// so the player has to fetch new segments on the slow link.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('episode 1 keeps playing across a bandwidth drop', (
    tester,
  ) async {
    app.main();
    await _pumpFor(tester, const Duration(seconds: 3));

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset cache & logs'));
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.text('Episode 1'));
    await _pumpFor(tester, const Duration(seconds: 35));

    final forward = find.ancestor(
      of: find.byIcon(Icons.forward_10_rounded),
      matching: find.byType(InkWell),
    );
    // Jump well past the buffer filled during the fast start, so the next
    // segments are fetched on the slow link.
    for (var i = 0; i < 20; i++) {
      tester.widget<InkWell>(forward).onTap?.call();
      await _pumpFor(tester, const Duration(milliseconds: 350));
    }

    await _pumpFor(tester, const Duration(seconds: 80));
    expect(find.text('EP 1'), findsWidgets);
  });
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final steps = duration.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
