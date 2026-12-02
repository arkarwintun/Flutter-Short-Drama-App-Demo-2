import 'dart:developer' as developer;

abstract final class AppLogger {
  static void info(String message, {String tag = 'ShortDrama'}) {
    final line = '[${DateTime.now().toIso8601String()}][$tag] $message';
    developer.log(line, name: tag);
    // ignore: avoid_print
    print(line);
  }

  static void session(String message) => info(message, tag: 'PlaybackSession');

  static void network(String message) => info(message, tag: 'Network');

  static void entitlement(String message) => info(message, tag: 'Entitlement');
}
