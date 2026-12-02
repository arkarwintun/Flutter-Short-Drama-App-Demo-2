import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/catalog/domain/entities/series_catalog.dart';

import '../../../helpers/test_fixtures.dart';

void main() {
  late SeriesCatalog catalog;

  setUp(() {
    catalog = buildTestCatalog();
  });

  test('playlist is trailer then four episodes', () {
    expect(catalog.playlist, hasLength(5));
    expect(catalog.playlist.first.id, 'trailer');
    expect(catalog.episodes.map((e) => e.id), ['ep1', 'ep2', 'ep3', 'ep4']);
  });

  test('byId resolves trailer and episodes', () {
    expect(catalog.byId('trailer')?.title, 'Official Trailer');
    expect(catalog.byId('ep3')?.isFree, isFalse);
    expect(catalog.byId('missing'), isNull);
  });

  test('nextAfter walks trailer -> eps and stops after last', () {
    expect(catalog.nextAfter('trailer')?.id, 'ep1');
    expect(catalog.nextAfter('ep2')?.id, 'ep3');
    expect(catalog.nextAfter('ep4'), isNull);
  });

  test('ep1 HLS ladder has low and high bitrate variants', () {
    final ep1 = catalog.byId('ep1')!;
    expect(ep1.isNetworkTestTarget, isTrue);
    expect(ep1.mediaType, MediaType.hls);

    final low =
        ep1.renditions.map((r) => r.bandwidthBps).reduce((a, b) => a < b ? a : b);
    final high =
        ep1.renditions.map((r) => r.bandwidthBps).reduce((a, b) => a > b ? a : b);
    expect(low, lessThanOrEqualTo(350000));
    expect(high, greaterThanOrEqualTo(1200000));
  });

  test('all media urls are unique', () {
    final urls = catalog.playlist.map((e) => e.mediaUrl).toSet();
    expect(urls.length, catalog.playlist.length);
  });
}
