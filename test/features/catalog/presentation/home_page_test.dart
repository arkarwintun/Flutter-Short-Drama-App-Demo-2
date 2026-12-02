import 'package:flutter_test/flutter_test.dart';

import '../../../robot.dart';

void main() {
  testWidgets('home shows free and locked episodes', (tester) async {
    final r = Robot(tester);
    await r.catalog.pumpHomePage();
    r.catalog.expectHomeLoaded();

    await r.catalog.scrollToEpisodes();
    r.catalog.expectFreeAndLockedRows();
  });

  testWidgets('home shows overridden catalog title', (tester) async {
    final r = Robot(tester);
    await r.catalog.pumpApp();
    r.catalog.expectHomeLoaded();
    r.catalog.expectSeriesTitle('Midnight Orchard');
  });
}
