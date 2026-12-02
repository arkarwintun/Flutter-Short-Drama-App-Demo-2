import '../../../../core/logging/app_logger.dart';
import '../../domain/entities/entitlement_state.dart';
import '../../domain/repositories/entitlement_repository.dart';
import '../datasources/entitlement_local_datasource.dart';

class EntitlementRepositoryImpl implements EntitlementRepository {
  EntitlementRepositoryImpl(this._local);

  final EntitlementLocalDataSource _local;

  @override
  Future<EntitlementState> load() {
    return _local.read();
  }

  @override
  Future<EntitlementState> purchaseEpisode(String episodeId) async {
    final current = await _local.read();
    final next = current.copyWith(
      purchasedEpisodeIds: {...current.purchasedEpisodeIds, episodeId},
    );
    await _local.write(next);
    AppLogger.entitlement(
      'purchase episode=$episodeId unlocked=${next.purchasedEpisodeIds}',
    );
    return next;
  }

  @override
  Future<EntitlementState> reset() async {
    await _local.clear();
    AppLogger.entitlement('cleared purchases');
    return const EntitlementState();
  }
}
