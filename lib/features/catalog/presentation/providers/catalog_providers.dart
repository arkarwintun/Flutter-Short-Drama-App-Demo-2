import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/catalog_local_datasource.dart';
import '../../data/datasources/catalog_remote_datasource.dart';
import '../../data/repositories/catalog_repository_impl.dart';
import '../../domain/entities/series_catalog.dart';
import '../../domain/repositories/catalog_repository.dart';

final catalogLocalDataSourceProvider = Provider<CatalogLocalDataSource>((ref) {
  return CatalogLocalDataSource();
});

final catalogRemoteDataSourceProvider = Provider<CatalogRemoteDataSource>((ref) {
  return CatalogRemoteDataSource();
});

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepositoryImpl(
    localDataSource: ref.watch(catalogLocalDataSourceProvider),
    remoteDataSource: ref.watch(catalogRemoteDataSourceProvider),
  );
});

final seriesCatalogProvider = FutureProvider<SeriesCatalog>((ref) async {
  return ref.watch(catalogRepositoryProvider).fetchSeries();
});
