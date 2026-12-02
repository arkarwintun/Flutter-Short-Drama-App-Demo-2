import 'package:flutter_test/flutter_test.dart';

import '../../../robot.dart';

void main() {
  testWidgets('unlock sheet shows price and completes purchase callback',
      (tester) async {
    final r = Robot(tester);
    await r.player.pumpUnlockSheet();
    await r.player.openUnlockSheet();

    r.player.expectUnlockSheetVisible();
    expect(
      find.textContaining('Does not unlock the other paid episodes'),
      findsOneWidget,
    );

    await r.player.confirmUnlockPurchase();
    r.player.expectPurchaseCompleted();
  });
}
