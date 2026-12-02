import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orchard/features/entitlement/domain/entities/entitlement_state.dart';
import 'package:orchard/features/player/presentation/widgets/episode_selector.dart';
import 'package:orchard/features/player/presentation/widgets/unlock_sheet.dart';

import '../../helpers/test_fixtures.dart';

class PlayerRobot {
  PlayerRobot(this.tester);
  final WidgetTester tester;

  String? lastSelectedEpisodeId;
  bool purchased = false;

  Future<void> pumpEpisodeSelector({
    String selectedId = 'ep2',
    EntitlementState entitlements = const EntitlementState(),
  }) async {
    final catalog = buildTestCatalog();
    lastSelectedEpisodeId = null;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpisodeSelector(
            playlist: catalog.playlist,
            selectedId: selectedId,
            entitlements: entitlements,
            onSelected: (id) => lastSelectedEpisodeId = id,
          ),
        ),
      ),
    );
  }

  Future<void> pumpUnlockSheet({String episodeId = 'ep3'}) async {
    purchased = false;
    final episode = buildTestCatalog().byId(episodeId)!;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    await showUnlockSheet(
                      context: context,
                      episode: episode,
                      onPurchase: () async {
                        purchased = true;
                      },
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> openUnlockSheet() async {
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Future<void> tapEpisodeChip(String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
  }

  Future<void> confirmUnlockPurchase() async {
    await tester.tap(find.textContaining('Unlock now'));
    await tester.pumpAndSettle();
  }

  Future<void> dismissUnlockSheet() async {
    await tester.tap(find.text('Keep browsing'));
    await tester.pumpAndSettle();
  }

  void expectSelectorLabels() {
    expect(find.text('Trailer'), findsOneWidget);
    expect(find.text('EP 1'), findsOneWidget);
    expect(find.text('EP 2'), findsOneWidget);
    expect(find.text('EP 3'), findsOneWidget);
  }

  void expectLockedChips(int count) {
    expect(find.text('Locked'), findsNWidgets(count));
  }

  void expectOwnedChip() {
    expect(find.text('Owned'), findsOneWidget);
  }

  void expectSelected(String episodeId) {
    expect(lastSelectedEpisodeId, episodeId);
  }

  void expectUnlockSheetVisible() {
    expect(find.text('Unlock to continue'), findsOneWidget);
    expect(find.textContaining(r'$1.99'), findsWidgets);
  }

  void expectPurchaseCompleted() {
    expect(purchased, isTrue);
    expect(find.text('Unlock to continue'), findsNothing);
  }
}
