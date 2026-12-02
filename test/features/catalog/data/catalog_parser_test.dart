import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/catalog/domain/entities/series_catalog.dart';

void main() {
  test('bundled catalog parses into one trailer and four episodes', () {
    final file = File('assets/catalog/series.json');
    final root = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final series = SeriesCatalog.fromJson(root);

    expect(series.title, 'Midnight Orchard');
    expect(series.trailer.isFree, isTrue);
    expect(series.episodes, hasLength(4));
    expect(series.episodes[0].isFree, isTrue);
    expect(series.episodes[1].isFree, isTrue);
    expect(series.episodes[2].isFree, isFalse);
    expect(series.episodes[3].isFree, isFalse);
    expect(series.episodes[0].isNetworkTestTarget, isTrue);
    expect(series.episodes[0].mediaType, MediaType.hls);
    expect(series.episodes[0].renditions.length, greaterThanOrEqualTo(2));

    final low = series.episodes[0].renditions
        .map((item) => item.bandwidthBps)
        .reduce((a, b) => a < b ? a : b);
    final high = series.episodes[0].renditions
        .map((item) => item.bandwidthBps)
        .reduce((a, b) => a > b ? a : b);
    expect(low, lessThanOrEqualTo(350000));
    expect(high, greaterThanOrEqualTo(1200000));

    final urls = series.playlist.map((item) => item.mediaUrl).toSet();
    expect(urls.length, series.playlist.length);
  });
}
