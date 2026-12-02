import '../../../catalog/domain/entities/series_catalog.dart';
import 'playback_telemetry.dart';

class PlayerViewState {
  const PlayerViewState({
    required this.series,
    required this.selected,
    required this.isLocked,
    required this.showUnlockPrompt,
    required this.telemetry,
    this.controllerInitialized = false,
  });

  final SeriesCatalog series;
  final Episode selected;
  final bool isLocked;
  final bool showUnlockPrompt;
  final PlaybackTelemetry telemetry;
  final bool controllerInitialized;

  PlayerViewState copyWith({
    SeriesCatalog? series,
    Episode? selected,
    bool? isLocked,
    bool? showUnlockPrompt,
    PlaybackTelemetry? telemetry,
    bool? controllerInitialized,
  }) {
    return PlayerViewState(
      series: series ?? this.series,
      selected: selected ?? this.selected,
      isLocked: isLocked ?? this.isLocked,
      showUnlockPrompt: showUnlockPrompt ?? this.showUnlockPrompt,
      telemetry: telemetry ?? this.telemetry,
      controllerInitialized:
          controllerInitialized ?? this.controllerInitialized,
    );
  }
}
