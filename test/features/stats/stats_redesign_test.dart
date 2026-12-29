import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/saved_game_store.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_result_mapping.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';
import 'package:kahwetne/features/stats/widgets/score_line_chart.dart';

class _Stats implements GameStatsStore {
  _Stats(this.records);

  final List<GameRecord> records;

  @override
  Future<List<GameRecord>> load(String game) async => records;

  @override
  Future<void> append(GameRecord record) async {}

  @override
  Future<void> clear(String game) async {}
}

class _Saved implements SavedGameStore {
  _Saved(this.value);

  final Map<String, dynamic>? value;

  @override
  Future<Map<String, dynamic>?> load(String game) async => value;

  @override
  Future<void> save(String game, Map<String, dynamic> json) async {}

  @override
  Future<void> clear(String game) async {}
}

final _now = DateTime(2026, 12, 29, 12);

Future<void> _pump(WidgetTester tester, {bool paused = false}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: GameStatsScreen(
      game: 'rami',
      title: 'Rami',
      store: _Stats([
        GameRecord(game: 'rami', playedAt: _now, won: true, score: 40),
        abandonedRecord(game: 'rami', at: _now),
      ]),
      savedGames: _Saved(paused ? {'n': 1} : null),
      now: () => _now,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('les parties arrêtées sont comptées hors taux', (tester) async {
    await _pump(tester);
    expect(find.text('100 %'), findsOneWidget);
    expect(find.text('Arrêtées · 1'), findsOneWidget);
    expect(find.textContaining('Parties arrêtées : 1'), findsOneWidget);
    expect(find.text('Une partie en pause t’attend'), findsNothing);
  });

  testWidgets('une sauvegarde signale la partie en pause', (tester) async {
    await _pump(tester, paused: true);
    expect(find.text('Une partie en pause t’attend'), findsOneWidget);
  });

  testWidgets('la légende ouvre la liste filtrée', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('stats-legend-stopped')));
    await tester.pumpAndSettle();
    expect(find.text('Arrêtée'), findsOneWidget);
    expect(find.text('Victoire'), findsNothing);
  });

  testWidgets('forme récente : un appui donne le détail', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('stats-form-0')));
    await tester.pump();
    expect(find.text('29/12 · Victoire · 40 pts'), findsOneWidget);
  });

  testWidgets('courbe : un appui affiche le score', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ScoreLineChart(values: [3, 9])),
    ));
    final box = tester.getRect(find.byType(ScoreLineChart));
    await tester.tapAt(Offset(box.right - 2, box.top + 20));
    await tester.pump();
    expect(find.text('Partie 2 : 9 pts'), findsOneWidget);
  });
}
