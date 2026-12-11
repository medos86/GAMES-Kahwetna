import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(int rank, [Suit suit = Suit.batons]) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

final _epees1 = ChkobbaCard(suit: Suit.epees, rank: 1, id: 'epees-1');

ChkobbaState _state({
  required List<ChkobbaCard> playerHand,
  required List<ChkobbaCard> table,
}) =>
    ChkobbaState(
      targetScore: 11,
      deck: const [],
      hands: {
        Player.player: playerHand,
        Player.opponent: [_epees1],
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

List<String> _ids(List<ChkobbaCard> cards) => [for (final c in cards) c.id];

void main() {
  final deniers3 = _card(3, Suit.deniers);
  final coupes4 = _card(4, Suit.coupes);
  final coupes9 = _card(9, Suit.coupes);
  final coupes5 = _card(5, Suit.coupes);

  group('playManual', () {
    test('pose sans prise possible : la carte reste sur le tapis', () {
      final s = _state(playerHand: [_card(2)], table: [coupes9]);
      final r = playManual(s, Player.player, 'batons-2', const []);
      expect(r.missed, isFalse);
      expect(r.captured, isEmpty);
      expect(_ids(r.state.table), containsAll(['batons-2', 'coupes-9']));
      expect(r.state.turn, Player.opponent);
    });

    test('jeter en ayant une prise : pose permise, sans capture obligatoire', () {
      final s = _state(playerHand: [_card(5)], table: [coupes5]);
      final r = playManual(s, Player.player, 'batons-5', const []);
      expect(r.missed, isFalse);
      expect(r.refused, isFalse);
      expect(r.captured, isEmpty);
      expect(_ids(r.state.table), containsAll(['batons-5', 'coupes-5']));
      expect(r.state.won[Player.player], isEmpty);
      expect(r.state.turn, Player.opponent);
    });

    test('prise valide : les cartes vont au joueur, sans prise ratée', () {
      final s = _state(
        playerHand: [_card(7)],
        table: [deniers3, coupes4, coupes9],
      );
      final r = playManual(
        s,
        Player.player,
        'batons-7',
        const ['deniers-3', 'coupes-4'],
      );
      expect(r.missed, isFalse);
      expect(
        _ids(r.state.won[Player.player]!),
        containsAll(['batons-7', 'deniers-3', 'coupes-4']),
      );
      expect(_ids(r.state.table), ['coupes-9']);
    });

    test('somme fausse : refusée, rien ne change', () {
      final s0 = _state(
        playerHand: [_card(7)],
        table: [deniers3, coupes4, coupes9],
      );
      final r = playManual(s0, Player.player, 'batons-7', const ['deniers-3']);
      expect(r.refused, isTrue);
      expect(r.missed, isFalse);
      expect(r.state, same(s0));
      expect(r.state.turn, Player.player);
      expect(_ids(r.state.hands[Player.player]!), ['batons-7']);
    });

    test('prise avec une seule possibilité : acceptée sans sélection extra', () {
      final s0 = _state(playerHand: [_card(5)], table: [coupes5]);
      final r = playManual(s0, Player.player, 'batons-5', const ['coupes-5']);
      expect(r.refused, isFalse);
      expect(
        _ids(r.state.won[Player.player]!),
        containsAll(['batons-5', 'coupes-5']),
      );
      expect(r.state.table, isEmpty);
    });
  });
}
