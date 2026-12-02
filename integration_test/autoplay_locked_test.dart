import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:orchard/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('finishing episode 2 opens the episode 3 unlock sheet', (
    tester,
  ) async {
    app.main();
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear purchases'));
    await _pumpFor(tester, const Duration(seconds: 1));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Night Market').last);
    await _pumpFor(tester, const Duration(seconds: 4));

    final screen = tester.getSize(find.byType(Scaffold).first);
    await tester.tapAt(Offset(screen.width / 2, screen.height / 3));
    await tester.pump();

    for (var i = 0; i < 8; i++) {
      if (find.text('Unlock to continue').evaluate().isNotEmpty) break;
      final forward = find.byIcon(Icons.forward_10_rounded);
      if (forward.evaluate().isEmpty) {
        await tester.tapAt(Offset(screen.width / 2, screen.height / 3));
        await tester.pump();
      }
      if (forward.evaluate().isEmpty) break;
      await tester.tap(forward);
      await _pumpFor(tester, const Duration(milliseconds: 500));
    }

    await _pumpFor(tester, const Duration(seconds: 3));

    expect(find.text('Unlock to continue'), findsOneWidget);
    expect(find.text('Episode locked'), findsOneWidget);
  });
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final steps = duration.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
