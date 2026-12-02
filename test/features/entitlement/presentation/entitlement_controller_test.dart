import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orchard/features/entitlement/domain/entities/entitlement_state.dart';
import 'package:orchard/features/entitlement/presentation/providers/entitlement_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../mocks.dart';
import '../entitlement_robot.dart';

void main() {
  ProviderContainer makeContainer(MockEntitlementRepository repository) {
    final container = ProviderContainer(
      overrides: [
        entitlementRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUpAll(() {
    registerFallbackValue(
      const AsyncData<EntitlementState>(EntitlementState()),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('EntitlementController', () {
    test('build loads empty entitlement state', () async {
      final repository = EntitlementRobot.buildRepository();
      final container = makeContainer(repository);

      final state = await container.read(entitlementControllerProvider.future);

      expect(state.purchasedEpisodeIds, isEmpty);
      verify(() => repository.load()).called(1);
    });

    test('purchaseEpisode unlocks only that episode', () async {
      final repository = EntitlementRobot.buildRepository();
      final container = makeContainer(repository);
      final listener = Listener<AsyncValue<EntitlementState>>();

      container.listen(
        entitlementControllerProvider,
        listener.call,
        fireImmediately: true,
      );

      await container.read(entitlementControllerProvider.future);

      await container
          .read(entitlementControllerProvider.notifier)
          .purchaseEpisode('ep3');

      final owned = container.read(entitlementControllerProvider).requireValue;
      expect(owned.purchasedEpisodeIds, {'ep3'});
      expect(owned.hasAccess(episodeId: 'ep3', isFree: false), isTrue);
      expect(owned.hasAccess(episodeId: 'ep4', isFree: false), isFalse);
      verify(() => repository.purchaseEpisode('ep3')).called(1);
    });

    test('purchaseEpisode failure surfaces AsyncError', () async {
      final repository = EntitlementRobot.buildRepository(
        onPurchase: (_) async => throw Exception('payment failed'),
      );
      final container = makeContainer(repository);

      await container.read(entitlementControllerProvider.future);

      await container
          .read(entitlementControllerProvider.notifier)
          .purchaseEpisode('ep3');

      expect(
        container.read(entitlementControllerProvider),
        isA<AsyncError<EntitlementState>>(),
      );
      verify(() => repository.purchaseEpisode('ep3')).called(1);
    });

    test('reset clears purchases', () async {
      final repository = EntitlementRobot.buildRepository(
        initial: const EntitlementState(purchasedEpisodeIds: {'ep3'}),
      );
      final container = makeContainer(repository);

      await container.read(entitlementControllerProvider.future);
      await container.read(entitlementControllerProvider.notifier).reset();

      final cleared =
          container.read(entitlementControllerProvider).requireValue;
      expect(cleared.purchasedEpisodeIds, isEmpty);
      verify(() => repository.reset()).called(1);
    });

    test('canWatch respects free and purchased episodes', () async {
      final repository = EntitlementRobot.buildRepository(
        initial: const EntitlementState(purchasedEpisodeIds: {'ep3'}),
      );
      final container = makeContainer(repository);
      await container.read(entitlementControllerProvider.future);

      final notifier = container.read(entitlementControllerProvider.notifier);
      expect(notifier.canWatch(episodeId: 'ep1', isFree: true), isTrue);
      expect(notifier.canWatch(episodeId: 'ep3', isFree: false), isTrue);
      expect(notifier.canWatch(episodeId: 'ep4', isFree: false), isFalse);
    });
  });
}
