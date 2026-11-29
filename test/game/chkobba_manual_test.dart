import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(int rank, [ChkobbaSuit suit = ChkobbaSuit.batons]) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

ChkobbaState _state({
  required List<ChkobbaCard> playerHand,
  required List<ChkobbaCard> table,
  List<ChkobbaCard> opponentHand = const [],
}) =>
    ChkobbaState(
      targetScore: 11,
      deck: const [],
      hands: {
        Player.player: playerHand,
        Player.opponent: opponentHand.isEmpty
            ? [ChkobbaCard(suit: ChkobbaSuit.epees, rank: 1, id: 'epees-1')]
            : opponentHand,
      },
      table: table,
      won: {Player.player: const [], Player.opponent: const []},
      chkobbas: {Player.player: 0, Player.opponent: 0},
      scores: {Player.player: 0, Player.opponent: 0},
      lastCapturer: null,
      turn: Player.player,
      starter: Player.player,
      round: 1,
      winner: null,
    );

void main() {
  group('playManual', () {
    test('pose sans prise possible : la carte reste sur le tapis', () {
      final s = _state(playerHand: [_card(2)], table: [_card(9, ChkobbaSuit.coupes)]);
      final r = playManual(s, Player.player, 'batons-2', const []);
      expect(r.missed, isFalse);
      expect(r.captured, isEmpty);
      expect(r.state.table.map((c) => c.id), contains('batons-2'));
      expect(r.state.turn, Player.opponent);
    });

    test('jeter alors qu\'une prise existe : prise ratée, la carte part à l\'adversaire', () {
      final s = _state(playerHand: [_card(5)], table: [_card(5, ChkobbaSuit.coupes)]);
      final r = playManual(s, Player.player, 'batons-5', const []);
      expect(r.missed, isTrue);
      expect(r.state.won[Player.opponent]!.map((c) => c.id),
          containsAll(['batons-5', 'coupes-5']));
      expect(r.state.won[Player.player], isEmpty);
      expect(r.state.table, isEmpty);
      expect(r.state.turn, Player.player);
    });

    test('prise valide : les cartes vont au joueur, sans prise ratée', () {
      final s = _state(
        playerHand: [_card(7)],
        table: [_card(3, ChkobbaSuit.deniers), _card(4, ChkobbaSuit.coupes), _card(9, ChkobbaSuit.coupes)],
      );
      final r = playManual(s, Player.player, 'batons-7', const ['deniers-3', 'coupes-4']);
      expect(r.missed, isFalse);
      expect(r.state.won[Player.player]!.map((c) => c.id),
          containsAll(['batons-7', 'deniers-3', 'coupes-4']));
      expect(r.state.table.map((c) => c.id), ['coupes-9']);
    });

    test('somme fausse : prise ratée, l\'adversaire prend la carte et sa meilleure prise', () {
      final s = _state(
        playerHand: [_card(7)],
        table: [_card(3, ChkobbaSuit.deniers), _card(4, ChkobbaSuit.coupes), _card(9, ChkobbaSuit.coupes)],
      );
      final r = playManual(s, Player.player, 'batons-7', const ['deniers-3']);
      expect(r.missed, isTrue);
      expect(r.state.won[Player.opponent]!.map((c) => c.id),
          containsAll(['batons-7', 'deniers-3', 'coupes-4']));
      expect(r.state.table.map((c) => c.id), ['coupes-9']);
      expect(r.state.chkobbas[Player.opponent], 0);
    });

    test('prise ratée qui vide le tapis : chkobba pour l\'adversaire', () {
      final s = _state(playerHand: [_card(5)], table: [_card(5, ChkobbaSuit.coupes)]);
      final r = playManual(s, Player.player, 'batons-5', const []);
      expect(r.chkobba, isTrue);
      expect(r.state.chkobbas[Player.opponent], 1);
      expect(r.state.chkobbas[Player.player], 0);
    });
  });
}
