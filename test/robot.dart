import 'package:flutter_test/flutter_test.dart';

import 'features/catalog/catalog_robot.dart';
import 'features/entitlement/entitlement_robot.dart';
import 'features/player/player_robot.dart';

/// Facade aggregating feature robots (shopping_customer pattern).
/// Feature folders mirror `lib/features/`.
class Robot {
  Robot(this.tester)
      : catalog = CatalogRobot(tester),
        entitlement = EntitlementRobot(tester),
        player = PlayerRobot(tester);

  final WidgetTester tester;
  final CatalogRobot catalog;
  final EntitlementRobot entitlement;
  final PlayerRobot player;
}
