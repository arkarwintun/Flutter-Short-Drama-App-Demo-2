import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../logging/evidence_log.dart';

/// Clears temp/cache dirs when we can. Skips the playback log file.
abstract final class MediaCache {
  static Future<int> clear() async {
    var deleted = 0;
    final roots = <Directory>[];

    try {
      roots.add(await getTemporaryDirectory());
    } catch (_) {}
    try {
      roots.add(await getApplicationSupportDirectory());
    } catch (_) {}
    try {
      final docs = await getApplicationDocumentsDirectory();
      final cacheSibling = Directory('${docs.parent.path}/cache');
      if (await cacheSibling.exists()) roots.add(cacheSibling);
    } catch (_) {}

    for (final root in roots) {
      if (!await root.exists()) continue;
      await for (final entity in root.list(recursive: true, followLinks: false)) {
        try {
          if (entity is File) {
            if (entity.path.endsWith('playback_evidence.log')) continue;
            await entity.delete();
            deleted += 1;
          }
        } catch (_) {}
      }
    }

    await EvidenceLog.mark(
      'Media cache clear attempted deletedFiles=$deleted',
      tag: 'Cache',
    );
    return deleted;
  }
}
