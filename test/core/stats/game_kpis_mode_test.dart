import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_kpis.dart';
import 'package:kahwetne/core/stats/game_record.dart';

GameRecord _r(bool won, {String mode = kStatsModeSolo, String? difficulty}) =>
    GameRecord(
      game: 'coinche',
      playedAt: DateTime.utc(2026, 11, 1),
      won: won,
      score: 0,
      mode: mode,
      difficulty: difficulty,
    );

void main() {
  test('filtre par mode solo / en ligne', () {
    final records = [
      _r(true),
      _r(false),
      _r(true, mode: kStatsModeOnline),
      _r(true, mode: kStatsModeOnline),
    ];
    expect(GameKpis.compute(records, mode: kStatsModeSolo).played, 2);
    final online = GameKpis.compute(records, mode: kStatsModeOnline);
    expect(online.played, 2);
    expect(online.wins, 2);
  });

  test('sans filtre de mode, toutes les parties comptent', () {
    final records = [_r(true), _r(true, mode: kStatsModeOnline)];
    expect(GameKpis.compute(records).played, 2);
  });

  test('mode et niveau se combinent', () {
    final records = [
      _r(true, mode: kStatsModeOnline, difficulty: 'facile'),
      _r(false, mode: kStatsModeOnline, difficulty: 'difficile'),
      _r(true, difficulty: 'facile'),
    ];
    final k = GameKpis.compute(
      records,
      mode: kStatsModeOnline,
      difficulty: 'facile',
    );
    expect(k.played, 1);
    expect(k.wins, 1);
  });
}
