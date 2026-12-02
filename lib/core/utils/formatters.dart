String formatPrice({required int cents, required String currency}) {
  final amount = cents / 100;
  return '\$${amount.toStringAsFixed(2)}';
}

String formatClock(Duration value) {
  final totalSeconds = value.inSeconds.clamp(0, 359999);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

String formatCompactDuration(Duration value) {
  if (value.inMilliseconds < 1000) {
    return '${value.inMilliseconds} ms';
  }
  final seconds = value.inMilliseconds / 1000;
  return '${seconds.toStringAsFixed(1)} s';
}
