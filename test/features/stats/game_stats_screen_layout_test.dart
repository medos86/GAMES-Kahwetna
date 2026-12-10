import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';

class _EmptyStore implements GameStatsStore {
  @override
  Future<List<GameRecord>> load(String game) async => const [];

  @override
  Future<void> append(GameRecord record) async {}

  @override
  Future<void> clear(String game) async {}
}

void main() {
  testWidgets('écran Stats : fond opaque, sans TabBar (#1296)', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: GameStatsScreen(
        game: 'rami',
        title: 'Rami',
        store: _EmptyStore(),
        now: () => DateTime(2026, 12, 1, 12),
      ),
    ));
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, ComicPalette.paper);
    expect(find.byType(TabBar), findsNothing);
  });

  testWidgets('onglets Résumé, Parties, Records cliquables (#1296)',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: GameStatsScreen(
        game: 'rami',
        title: 'Rami',
        store: _EmptyStore(),
        now: () => DateTime(2026, 12, 1, 12),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Records'));
    await tester.pumpAndSettle();
    expect(find.text('Victoire la plus rapide'), findsOneWidget);
  });
}
