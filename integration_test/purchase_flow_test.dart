import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:orchard/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('buying episode 3 leaves episode 4 locked', (tester) async {
    app.main();
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear purchases'));
    await _pumpFor(tester, const Duration(seconds: 1));

    final list = find.byType(CustomScrollView);
    await tester.drag(list, const Offset(0, -900));
    await tester.pumpAndSettle();

    expect(find.text('Locked'), findsWidgets);

    await tester.tap(find.text('Locked Gate').last);
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.text('Episode locked'), findsOneWidget);

    await tester.tap(find.text('Unlock to watch'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Unlock now'));
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await _pumpFor(tester, const Duration(seconds: 1));

    expect(find.text('Owned'), findsWidgets);
    expect(find.text('Locked'), findsWidgets);
    expect(find.text('Last Harvest'), findsWidgets);
  });
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final steps = duration.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
