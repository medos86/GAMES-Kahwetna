import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_kpis.dart';
import 'package:kahwetne/core/stats/game_record.dart';

GameRecord _r(
  bool won, {
  int score = 0,
  int? seconds,
  String? difficulty,
  DateTime? at,
}) =>
    GameRecord(
      game: 'rami',
      playedAt: at ?? DateTime.utc(2026, 11, 1),
      won: won,
      score: score,
      difficulty: difficulty,
      durationSeconds: seconds,
    );

void main() {
  test('historique vide : aucun indicateur', () {
    final k = GameKpis.compute([]);
    expect(k.played, 0);
    expect(k.winRate, isNull);
    expect(k.bestScore, isNull);
    expect(k.currentStreak, 0);
  });

  test('taux de victoire et défaites', () {
    final k = GameKpis.compute([_r(true), _r(false), _r(true), _r(false)]);
    expect(k.played, 4);
    expect(k.wins, 2);
    expect(k.losses, 2);
    expect(k.winRate, 0.5);
  });

  test('série en cours et meilleure série de victoires', () {
    final k = GameKpis.compute([
      _r(true),
      _r(true),
      _r(true),
      _r(false),
      _r(true),
      _r(true),
    ]);
    expect(k.bestWinStreak, 3);
    expect(k.currentStreak, 2);
  });

  test('série en cours négative après des défaites', () {
    final k = GameKpis.compute([_r(true), _r(false), _r(false)]);
    expect(k.currentStreak, -2);
    expect(k.bestWinStreak, 1);
  });

  test('meilleur score et victoire la plus rapide', () {
    final k = GameKpis.compute([
      _r(true, score: 40, seconds: 900),
      _r(false, score: 70, seconds: 100),
      _r(true, score: 55, seconds: 600),
    ]);
    expect(k.bestScore, 70);
    expect(k.fastestWinSeconds, 600);
  });

  test('filtre par difficulté', () {
    final k = GameKpis.compute(
      [
        _r(true, difficulty: 'facile'),
        _r(false, difficulty: 'difficile'),
        _r(true, difficulty: 'difficile'),
      ],
      difficulty: 'difficile',
    );
    expect(k.played, 2);
    expect(k.wins, 1);
  });

  test('filtre par période (since inclus)', () {
    final since = DateTime.utc(2026, 11, 15);
    final k = GameKpis.compute(
      [
        _r(true, at: DateTime.utc(2026, 11, 1)),
        _r(false, at: DateTime.utc(2026, 11, 15)),
        _r(true, at: DateTime.utc(2026, 11, 20)),
      ],
      since: since,
    );
    expect(k.played, 2);
    expect(k.wins, 1);
  });
}
