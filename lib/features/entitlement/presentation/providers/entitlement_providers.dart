import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/entitlement_local_datasource.dart';
import '../../data/repositories/entitlement_repository_impl.dart';
import '../../domain/entities/entitlement_state.dart';
import '../../domain/repositories/entitlement_repository.dart';

final entitlementLocalDataSourceProvider =
    Provider<EntitlementLocalDataSource>((ref) {
  return EntitlementLocalDataSource();
});

final entitlementRepositoryProvider = Provider<EntitlementRepository>((ref) {
  return EntitlementRepositoryImpl(
    ref.watch(entitlementLocalDataSourceProvider),
  );
});

final entitlementControllerProvider =
    AsyncNotifierProvider<EntitlementController, EntitlementState>(
  EntitlementController.new,
);

class EntitlementController extends AsyncNotifier<EntitlementState> {
  EntitlementRepository get _repository =>
      ref.read(entitlementRepositoryProvider);

  @override
  Future<EntitlementState> build() {
    return _repository.load();
  }

  Future<void> purchaseEpisode(String episodeId) async {
    state = const AsyncLoading<EntitlementState>().copyWithPrevious(state);
    state = await AsyncValue.guard(
      () => _repository.purchaseEpisode(episodeId),
    );
  }

  Future<void> reset() async {
    state = const AsyncLoading<EntitlementState>().copyWithPrevious(state);
    state = await AsyncValue.guard(_repository.reset);
  }

  bool canWatch({required String episodeId, required bool isFree}) {
    final current = state.valueOrNull ?? const EntitlementState();
    return current.hasAccess(episodeId: episodeId, isFree: isFree);
  }
}
