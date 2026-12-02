import 'package:mocktail/mocktail.dart';
import 'package:orchard/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:orchard/features/entitlement/domain/repositories/entitlement_repository.dart';

class MockCatalogRepository extends Mock implements CatalogRepository {}

class MockEntitlementRepository extends Mock implements EntitlementRepository {}

/// Riverpod listener spy used in controller unit tests.
class Listener<T> extends Mock {
  void call(T? previous, T next);
}
