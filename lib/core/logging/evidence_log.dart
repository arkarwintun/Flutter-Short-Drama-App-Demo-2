import 'dart:collection';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app_logger.dart';

/// In-memory ring buffer + on-disk playback log.
abstract final class EvidenceLog {
  static const _maxLines = 2000;
  static final Queue<String> _lines = Queue<String>();
  static File? _file;
  static bool _ready = false;

  static Future<void> ensureReady() async {
    if (_ready) return;
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/playback_evidence.log');
    if (!await _file!.exists()) {
      await _file!.create(recursive: true);
      await _file!.writeAsString(
        '# playback log\n'
        '# started ${DateTime.now().toIso8601String()}\n',
      );
    }
    _ready = true;
  }

  static Future<void> mark(String message, {String tag = 'Evidence'}) async {
    await ensureReady();
    final line = '[${DateTime.now().toIso8601String()}][$tag] $message';
    _lines.addLast(line);
    while (_lines.length > _maxLines) {
      _lines.removeFirst();
    }
    AppLogger.info(message, tag: tag);
    try {
      await _file!.writeAsString('$line\n', mode: FileMode.append, flush: true);
    } catch (_) {}
  }

  static Future<void> marker(String scenario, String event) {
    return mark('scenario=$scenario event=$event', tag: 'NetworkTest');
  }

  static String dump() => _lines.join('\n');

  static Future<String> readFile() async {
    await ensureReady();
    return _file!.readAsString();
  }

  static Future<void> copyToClipboard() async {
    final body = await readFile();
    await Clipboard.setData(ClipboardData(text: body));
    await mark('Playback log copied (${body.length} chars)');
  }

  static Future<void> clearFile() async {
    await ensureReady();
    _lines.clear();
    await _file!.writeAsString(
      '# playback log\n'
      '# cleared ${DateTime.now().toIso8601String()}\n',
    );
  }
}
