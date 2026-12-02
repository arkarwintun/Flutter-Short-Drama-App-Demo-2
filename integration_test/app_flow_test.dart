import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/robot.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('catalog → locked episode → unlock sheet flow', (tester) async {
    final r = Robot(tester);
    await r.catalog.pumpApp();

    r.catalog.expectHomeLoaded();

    await r.catalog.scrollToLockedEpisodes();
    await r.catalog.tapEpisodeTitle('Locked Gate');
    await r.catalog.openUnlockFromLockedGate();

    r.entitlement.expectUnlockSheet();
    expect(find.textContaining(r'$1.99'), findsWidgets);

    await r.player.dismissUnlockSheet();
    r.entitlement.expectUnlockSheetDismissed();
  });
}
