import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/app/app.dart';

import '../robot.dart';

void main() {
  testWidgets('app opens on home', (tester) async {
    final r = Robot(tester);
    await r.catalog.pumpApp();

    expect(find.byType(ShortDramaApp), findsOneWidget);
    r.catalog.expectHomeLoaded();
  });
}
