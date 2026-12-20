import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_record.dart';

void main() {
  final at = DateTime.utc(2026, 12, 1, 10);

  test('ancienne entrée sans mode est lue comme solo', () {
    final r = GameRecord.fromJson({
      'game': 'rami',
      'playedAt': at.toIso8601String(),
      'won': true,
      'score': 12,
    });
    expect(r, isNotNull);
    expect(r!.mode, kStatsModeSolo);
    expect(r.isOnline, isFalse);
    expect(r.players, isEmpty);
  });

  test('partie en ligne garde les résultats par joueur', () {
    final record = GameRecord(
      game: 'chkobba',
      playedAt: at,
      won: true,
      score: 21,
      mode: kStatsModeOnline,
      players: const [
        PlayerResult(player: 'alice', score: 21, won: true, rank: 1),
        PlayerResult(player: 'bob', score: 14, won: false, rank: 2),
      ],
    );
    final back = GameRecord.fromJson(record.toJson());
    expect(back, record);
    expect(back!.isOnline, isTrue);
    expect(back.players.length, 2);
    expect(back.players.first.player, 'alice');
  });

  test('joueurs invalides ignorés à la lecture', () {
    final r = GameRecord.fromJson({
      'game': 'domino',
      'playedAt': at.toIso8601String(),
      'won': false,
      'score': 3,
      'mode': 'online',
      'players': [
        {'player': 'ok', 'score': 1, 'won': false},
        {'player': 42, 'score': 'x'},
      ],
    });
    expect(r!.players.map((p) => p.player), ['ok']);
  });

  test('mode inconnu retombe sur solo', () {
    final r = GameRecord.fromJson({
      'game': 'ludo',
      'playedAt': at.toIso8601String(),
      'won': false,
      'score': 1,
      'mode': 'bizarre',
    });
    expect(r!.mode, kStatsModeSolo);
  });
}
