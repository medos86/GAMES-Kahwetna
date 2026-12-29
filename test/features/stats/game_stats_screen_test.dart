import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';

class _FakeStore implements GameStatsStore {
  _FakeStore(this.records);

  final List<GameRecord> records;

  @override
  Future<List<GameRecord>> load(String game) async => records;

  @override
  Future<void> append(GameRecord record) async {}

  @override
  Future<void> clear(String game) async {}
}

final _now = DateTime(2026, 12, 1, 12);

GameRecord _rec(bool won, int score, {int daysAgo = 0, int? seconds}) =>
    GameRecord(
      game: 'rami',
      playedAt: _now.subtract(Duration(days: daysAgo)),
      won: won,
      score: score,
      difficulty: 'moyen',
      durationSeconds: seconds,
    );

Future<void> _pump(WidgetTester tester, List<GameRecord> records) async {
  await tester.pumpWidget(MaterialApp(
    home: GameStatsScreen(
      game: 'rami',
      title: 'Rami',
      store: _FakeStore(records),
      now: () => _now,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('résumé affiche taux de victoire, meilleur score et série',
      (tester) async {
    await _pump(tester, [
      _rec(true, 80, daysAgo: 2),
      _rec(false, 30, daysAgo: 1),
      _rec(true, 50),
    ]);
    expect(find.text('67 %'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('1 victoire'), findsOneWidget);
  });

  testWidgets('onglet Parties liste les parties, la plus récente en premier',
      (tester) async {
    await _pump(tester, [_rec(false, 30, daysAgo: 1), _rec(true, 50)]);
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('Victoire'), findsOneWidget);
    expect(find.text('Défaite'), findsOneWidget);
    expect(find.text('50 pts'), findsOneWidget);
  });

  testWidgets('onglet Records affiche la victoire la plus rapide',
      (tester) async {
    await _pump(tester, [_rec(true, 40, seconds: 125)]);
    await tester.tap(find.text('Records'));
    await tester.pumpAndSettle();
    expect(find.text('Victoire la plus rapide'), findsOneWidget);
    expect(find.text('2:05'), findsOneWidget);
  });

  testWidgets('filtre 7 j exclut les parties plus anciennes', (tester) async {
    await _pump(tester, [
      _rec(false, 10, daysAgo: 10),
      _rec(true, 20, daysAgo: 1),
    ]);
    expect(find.text('50 %'), findsOneWidget);
    await tester.tap(find.text('7 j'));
    await tester.pumpAndSettle();
    expect(find.text('100 %'), findsOneWidget);
  });

  testWidgets('sans parties, l onglet Parties affiche un message vide',
      (tester) async {
    await _pump(tester, []);
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune partie sur cette période'), findsOneWidget);
  });

  testWidgets('daltonien retiré du dashboard', (tester) async {
    tester.view.physicalSize = const Size(400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, [_rec(true, 50)]);
    expect(find.text('Daltonien'), findsNothing);
    expect(find.text('● moyen'), findsOneWidget);
  });
}
