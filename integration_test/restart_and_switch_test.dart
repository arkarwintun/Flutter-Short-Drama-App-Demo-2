import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:orchard/app/app.dart';
import 'package:orchard/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('owned episode 3 survives a relaunch, then episode 4 stays locked', (
    tester,
  ) async {
    app.main();
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear purchases'));
    await _pumpFor(tester, const Duration(seconds: 1));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Locked Gate').last);
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.text('Episode locked'), findsOneWidget);

    await tester.tap(find.text('Unlock to watch'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Unlock now'));
    await _pumpFor(tester, const Duration(seconds: 2));

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await _pumpFor(tester, const Duration(seconds: 1));

    runApp(
      const ProviderScope(
        child: ShortDramaApp(),
      ),
    );
    await _pumpFor(tester, const Duration(seconds: 2));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();

    expect(find.text('Owned'), findsWidgets);
    expect(find.text('Locked'), findsWidgets);

    await tester.tap(find.text('Locked Gate').last);
    await _pumpFor(tester, const Duration(seconds: 2));
    expect(find.text('Episode locked'), findsNothing);

    await tester.tap(find.text('Trailer').last);
    await _pumpFor(tester, const Duration(milliseconds: 700));
    await tester.tap(find.text('EP 1').last);
    await _pumpFor(tester, const Duration(milliseconds: 700));
    await tester.tap(find.text('EP 2').last);
    await _pumpFor(tester, const Duration(milliseconds: 700));
    await tester.drag(find.byType(ListView).last, const Offset(-240, 0));
    await tester.pump();
    await tester.tap(find.text('EP 4').last);
    await _pumpFor(tester, const Duration(seconds: 1));

    expect(find.text('Episode locked'), findsOneWidget);
  });
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final steps = duration.inMilliseconds ~/ 100;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
