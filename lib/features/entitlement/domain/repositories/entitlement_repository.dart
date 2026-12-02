import '../entities/entitlement_state.dart';

abstract class EntitlementRepository {
  Future<EntitlementState> load();
  Future<EntitlementState> purchaseEpisode(String episodeId);
  Future<EntitlementState> reset();
}
