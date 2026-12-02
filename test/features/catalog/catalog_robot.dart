import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orchard/app/app.dart';
import 'package:orchard/features/catalog/domain/entities/series_catalog.dart';
import 'package:orchard/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:orchard/features/catalog/presentation/pages/home_page.dart';
import 'package:orchard/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:orchard/features/entitlement/domain/entities/entitlement_state.dart';
import 'package:orchard/features/entitlement/domain/repositories/entitlement_repository.dart';
import 'package:orchard/features/entitlement/presentation/providers/entitlement_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_fixtures.dart';
import '../../helpers/test_http_overrides.dart';
import '../../mocks.dart';
import '../entitlement/entitlement_robot.dart';

class CatalogRobot {
  CatalogRobot(this.tester);
  final WidgetTester tester;
  late ProviderContainer container;

  static MockCatalogRepository buildRepository({
    Future<SeriesCatalog> Function()? onFetchSeries,
  }) {
    final repository = MockCatalogRepository();
    when(() => repository.fetchSeries()).thenAnswer(
      (_) => onFetchSeries != null
          ? onFetchSeries()
          : Future.value(buildTestCatalog()),
    );
    return repository;
  }

  Future<void> pumpHomePage({
    CatalogRepository? catalogRepository,
    EntitlementRepository? entitlementRepository,
    SeriesCatalog? catalog,
    EntitlementState entitlements = const EntitlementState(),
    bool fullApp = false,
    bool overrideSurfaceSize = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    configureTestEnvironment();

    if (overrideSurfaceSize) {
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    final resolvedCatalog = catalog ?? buildTestCatalog();
    final catalogRepo = catalogRepository ??
        buildRepository(onFetchSeries: () async => resolvedCatalog);
    final entitlementRepo = entitlementRepository ??
        EntitlementRobot.buildRepository(initial: entitlements);

    container = ProviderContainer(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(catalogRepo),
        entitlementRepositoryProvider.overrideWithValue(entitlementRepo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: fullApp
            ? const ShortDramaApp()
            : const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp({
    CatalogRepository? catalogRepository,
    EntitlementRepository? entitlementRepository,
    SeriesCatalog? catalog,
    EntitlementState entitlements = const EntitlementState(),
  }) {
    return pumpHomePage(
      catalogRepository: catalogRepository,
      entitlementRepository: entitlementRepository,
      catalog: catalog,
      entitlements: entitlements,
      fullApp: true,
    );
  }

  Future<void> scrollToEpisodes() async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();
  }

  Future<void> scrollToLockedEpisodes() async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1400));
    await tester.pumpAndSettle();
  }

  Future<void> tapEpisodeTitle(String title) async {
    await tester.tap(find.text(title).last);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }

  Future<void> openUnlockFromLockedGate() async {
    final unlockSheetTitle = find.text('Unlock to continue');
    if (unlockSheetTitle.evaluate().isEmpty) {
      expect(find.text('Episode locked'), findsOneWidget);
      final unlockCta = find.text('Unlock to watch');
      await tester.ensureVisible(unlockCta);
      await tester.tap(unlockCta);
      await tester.pumpAndSettle();
    }
  }

  void expectHomeLoaded() {
    expect(find.text('Short Drama App'), findsOneWidget);
    expect(find.text('Midnight Orchard'), findsOneWidget);
    expect(find.text('Play Trailer'), findsOneWidget);
  }

  void expectSeriesTitle(String title) {
    expect(find.text(title), findsOneWidget);
  }

  void expectFreeAndLockedRows() {
    expect(find.text('Episode 1'), findsWidgets);
    expect(find.text('First Bloom'), findsWidgets);
    expect(find.text('Free'), findsWidgets);
    expect(find.text('Locked Gate'), findsWidgets);
    expect(find.text('Last Harvest'), findsWidgets);
    expect(find.text('Locked'), findsWidgets);
  }
}
