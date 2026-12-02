import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orchard/features/entitlement/domain/entities/entitlement_state.dart';
import 'package:orchard/features/entitlement/domain/repositories/entitlement_repository.dart';

import '../../mocks.dart';

class EntitlementRobot {
  EntitlementRobot(this.tester);
  final WidgetTester tester;

  static MockEntitlementRepository buildRepository({
    EntitlementState initial = const EntitlementState(),
    Future<EntitlementState> Function(String episodeId)? onPurchase,
    Future<EntitlementState> Function()? onReset,
  }) {
    final repository = MockEntitlementRepository();
    var current = initial;

    when(() => repository.load()).thenAnswer((_) async => current);
    when(() => repository.purchaseEpisode(any())).thenAnswer((invocation) async {
      final episodeId = invocation.positionalArguments.first as String;
      if (onPurchase != null) {
        current = await onPurchase(episodeId);
      } else {
        current = current.copyWith(
          purchasedEpisodeIds: {...current.purchasedEpisodeIds, episodeId},
        );
      }
      return current;
    });
    when(() => repository.reset()).thenAnswer((_) async {
      if (onReset != null) {
        current = await onReset();
      } else {
        current = const EntitlementState();
      }
      return current;
    });
    return repository;
  }

  void expectLockedLabel() {
    expect(find.text('Locked'), findsWidgets);
  }

  void expectOwnedLabel() {
    expect(find.text('Owned'), findsOneWidget);
  }

  void expectUnlockSheet() {
    expect(find.text('Unlock to continue'), findsOneWidget);
  }

  void expectUnlockSheetDismissed() {
    expect(find.text('Unlock to continue'), findsNothing);
  }
}
