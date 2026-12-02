class EntitlementState {
  const EntitlementState({
    this.purchasedEpisodeIds = const {},
  });

  final Set<String> purchasedEpisodeIds;

  bool hasAccess({required String episodeId, required bool isFree}) {
    if (isFree) return true;
    return purchasedEpisodeIds.contains(episodeId);
  }

  EntitlementState copyWith({Set<String>? purchasedEpisodeIds}) {
    return EntitlementState(
      purchasedEpisodeIds: purchasedEpisodeIds ?? this.purchasedEpisodeIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'purchaseModel': 'per_episode',
      'purchasedEpisodeIds': purchasedEpisodeIds.toList()..sort(),
    };
  }

  factory EntitlementState.fromJson(Map<String, dynamic> json) {
    final ids = (json['purchasedEpisodeIds'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toSet();
    return EntitlementState(purchasedEpisodeIds: ids);
  }
}
