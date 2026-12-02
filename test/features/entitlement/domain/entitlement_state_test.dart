import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/entitlement/domain/entities/entitlement_state.dart';

void main() {
  group('EntitlementState', () {
    test('free episodes are always accessible', () {
      const state = EntitlementState();
      expect(state.hasAccess(episodeId: 'trailer', isFree: true), isTrue);
      expect(state.hasAccess(episodeId: 'ep1', isFree: true), isTrue);
    });

    test('per-episode purchase unlocks only that episode', () {
      const fresh = EntitlementState();
      final owned = fresh.copyWith(purchasedEpisodeIds: {'ep3'});

      expect(owned.hasAccess(episodeId: 'ep3', isFree: false), isTrue);
      expect(owned.hasAccess(episodeId: 'ep4', isFree: false), isFalse);
    });

    test('json round-trip preserves purchased ids', () {
      final original = const EntitlementState().copyWith(
        purchasedEpisodeIds: {'ep4', 'ep3'},
      );
      final restored = EntitlementState.fromJson(original.toJson());

      expect(restored.purchasedEpisodeIds, {'ep3', 'ep4'});
      expect(restored.toJson()['purchaseModel'], 'per_episode');
      expect(restored.toJson()['purchasedEpisodeIds'], ['ep3', 'ep4']);
    });
  });
}
