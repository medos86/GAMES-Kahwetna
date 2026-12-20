import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_kpis.dart';
import 'package:kahwetne/core/stats/game_record.dart';

final _at = DateTime.utc(2026, 12, 1);

GameRecord _solo({bool won = true, String? difficulty}) => GameRecord(
      game: 'chkobba',
      playedAt: _at,
      won: won,
      score: 10,
      difficulty: difficulty,
    );

GameRecord _online({bool won = true}) => GameRecord(
      game: 'chkobba',
      playedAt: _at,
      won: won,
      score: 12,
      mode: kStatsModeOnline,
      players: const [
        PlayerResult(player: 'alice', score: 12, won: true, rank: 1),
        PlayerResult(player: 'bob', score: 8, won: false, rank: 2),
      ],
    );

void main() {
  test('par défaut une partie est solo et sans joueurs', () {
    final r = _solo();
    expect(r.mode, kStatsModeSolo);
    expect(r.isOnline, isFalse);
    expect(r.players, isEmpty);
  });

  test('une partie en ligne garde le résultat de chaque joueur (JSON)', () {
    final r = _online();
    final json = r.toJson();
    expect(json['mode'], 'online');
    expect(json['players'], hasLength(2));
    final back = GameRecord.fromJson(json);
    expect(back, r);
    expect(back!.players.first.player, 'alice');
    expect(back.players.last.rank, 2);
  });

  test('une ancienne entrée sans mode est lue comme solo', () {
    final legacy = {
      'game': 'rami',
      'playedAt': _at.toIso8601String(),
      'won': true,
      'score': 5,
    };
    final r = GameRecord.fromJson(legacy);
    expect(r, isNotNull);
    expect(r!.mode, kStatsModeSolo);
    expect(r.players, isEmpty);
  });

  test('un mode inconnu retombe sur solo', () {
    final r = GameRecord.fromJson({
      'game': 'rami',
      'playedAt': _at.toIso8601String(),
      'won': false,
      'score': 1,
      'mode': 'tournoi',
    });
    expect(r!.mode, kStatsModeSolo);
  });

  test('un joueur mal formé est ignoré sans perdre les autres', () {
    final r = GameRecord.fromJson({
      'game': 'rami',
      'playedAt': _at.toIso8601String(),
      'won': true,
      'score': 1,
      'mode': 'online',
      'players': [
        {'player': 'alice', 'score': 3, 'won': true},
        {'player': 42},
      ],
    });
    expect(r!.players.map((p) => p.player), ['alice']);
  });

  test('KPI filtrés par mode solo ou en ligne', () {
    final records = [_solo(), _online(won: false), _online(), _solo(won: false)];
    final online = GameKpis.compute(records, mode: kStatsModeOnline);
    expect(online.played, 2);
    expect(online.wins, 1);
    final solo = GameKpis.compute(records, mode: kStatsModeSolo);
    expect(solo.played, 2);
    expect(solo.wins, 1);
    expect(GameKpis.compute(records).played, 4);
  });

  test('KPI filtrés par mode et niveau ensemble', () {
    final records = [
      _solo(difficulty: 'facile'),
      _solo(difficulty: 'difficile', won: false),
      _online(),
    ];
    final k = GameKpis.compute(
      records,
      mode: kStatsModeSolo,
      difficulty: 'difficile',
    );
    expect(k.played, 1);
    expect(k.wins, 0);
  });
}
