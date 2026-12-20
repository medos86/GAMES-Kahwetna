import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_result_mapping.dart';
import 'package:kahwetne/game/common.dart';

void main() {
  final at = DateTime.utc(2026, 12, 20);

  test('Domino en ligne : mode online, jeu domino, un résultat par joueur', () {
    final r = dominoOnlineRecord(
      myUid: 'moi',
      seats: {'moi': Player.player, 'toi': Player.opponent},
      winner: Player.opponent,
      scores: {Player.player: 80, Player.opponent: 105},
      at: at,
    );
    expect(r.game, 'domino');
    expect(r.isOnline, isTrue);
    expect(r.won, isFalse);
    expect(r.score, 80);
    final byId = {for (final p in r.players) p.player: p};
    expect(byId['toi']!.won, isTrue);
    expect(byId['toi']!.rank, 1);
    expect(byId['moi']!.rank, 2);
  });

  test('pas de vainqueur : rangs inconnus', () {
    final r = chkobbaOnlineRecord(
      myUid: 'moi',
      seats: {'moi': Player.player, 'toi': Player.opponent},
      winner: null,
      scores: {Player.player: 0, Player.opponent: 0},
      at: at,
    );
    expect(r.players.every((p) => p.rank == null), isTrue);
  });
}
