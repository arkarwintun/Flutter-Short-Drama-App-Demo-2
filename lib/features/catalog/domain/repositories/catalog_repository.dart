import '../entities/series_catalog.dart';

abstract class CatalogRepository {
  Future<SeriesCatalog> fetchSeries();
}
