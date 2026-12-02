import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/entitlement/domain/entities/entitlement_state.dart';

import '../../../robot.dart';

void main() {
  testWidgets('shows selection and lock labels for each episode', (tester) async {
    final r = Robot(tester);
    await r.player.pumpEpisodeSelector();

    r.player.expectSelectorLabels();
    r.player.expectLockedChips(2);
    expect(find.text('Free'), findsWidgets);

    await r.player.tapEpisodeChip('EP 3');
    r.player.expectSelected('ep3');
  });

  testWidgets('owned paid episode shows Owned instead of Locked', (tester) async {
    final r = Robot(tester);
    await r.player.pumpEpisodeSelector(
      selectedId: 'ep3',
      entitlements: const EntitlementState(purchasedEpisodeIds: {'ep3'}),
    );

    r.player.expectOwnedChip();
    r.entitlement.expectOwnedLabel();
    expect(find.text('Locked'), findsOneWidget); // ep4 still locked
  });
}
