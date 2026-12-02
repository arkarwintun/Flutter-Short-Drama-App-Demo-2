import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/entitlement/data/datasources/entitlement_local_datasource.dart';
import 'package:orchard/features/entitlement/data/repositories/entitlement_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late EntitlementRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository = EntitlementRepositoryImpl(EntitlementLocalDataSource());
  });

  test('starts empty then persists per-episode purchase', () async {
    final fresh = await repository.load();
    expect(fresh.purchasedEpisodeIds, isEmpty);

    final afterPurchase = await repository.purchaseEpisode('ep3');
    expect(afterPurchase.purchasedEpisodeIds, {'ep3'});

    final reloaded = await repository.load();
    expect(reloaded.purchasedEpisodeIds, {'ep3'});
    expect(reloaded.hasAccess(episodeId: 'ep4', isFree: false), isFalse);
  });

  test('reset clears persisted purchases', () async {
    await repository.purchaseEpisode('ep3');
    final cleared = await repository.reset();
    expect(cleared.purchasedEpisodeIds, isEmpty);

    final reloaded = await repository.load();
    expect(reloaded.purchasedEpisodeIds, isEmpty);
  });
}
