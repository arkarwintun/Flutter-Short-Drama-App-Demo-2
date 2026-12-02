import '../../../../core/constants/app_constants.dart';
import '../../../../core/logging/app_logger.dart';
import '../../domain/entities/series_catalog.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_local_datasource.dart';
import '../datasources/catalog_remote_datasource.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl({
    required CatalogLocalDataSource localDataSource,
    required CatalogRemoteDataSource remoteDataSource,
  })  : _local = localDataSource,
        _remote = remoteDataSource;

  final CatalogLocalDataSource _local;
  final CatalogRemoteDataSource _remote;

  @override
  Future<SeriesCatalog> fetchSeries() async {
    final remoteUrl = AppConstants.remoteCatalogUrl.trim();
    if (remoteUrl.isNotEmpty) {
      try {
        AppLogger.info('Loading remote catalog: $remoteUrl');
        final json = await _remote.fetchCatalog(remoteUrl);
        return SeriesCatalog.fromJson(json);
      } catch (error) {
        AppLogger.info('Remote catalog failed, falling back to asset: $error');
      }
    }

    final json = await _local.loadBundledCatalog();
    AppLogger.info('Loaded bundled catalog asset');
    return SeriesCatalog.fromJson(json);
  }
}
