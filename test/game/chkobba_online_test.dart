import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/fair_deal.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_online.dart';
import 'package:kahwetne/game/common.dart';

void main() {
  group('Partie en ligne : état partagé (#1559)', () {
    test('le paquet ordonné contient 40 cartes uniques', () {
      final ids = chkobbaOrderedDeck().map((c) => c.id).toSet();
      expect(ids.length, 40);
    });

    test('distribution : 3 cartes par joueur, 4 sur le tapis, 30 au talon', () {
      final state = onlineStartState(chkobbaOrderedDeck());
      expect(state.hands[Player.player]!.length, 3);
      expect(state.hands[Player.opponent]!.length, 3);
      expect(state.table.length, 4);
      expect(state.deck.length, 30);
    });

    test('même paquet mélangé : même état sur les deux appareils', () {
      final seeds = {'a': 'aa11', 'b': 'bb22'};
      final first = fairShuffle(chkobbaOrderedDeck(), seeds);
      final second = fairShuffle(chkobbaOrderedDeck(), seeds);
      final a = onlineStartState(first).toJson();
      final b = onlineStartState(second).toJson();
      expect(a, b);
    });

    test('premier arrivé : Player.player, second : Player.opponent', () {
      expect(seatOf(['a', 'b'], 'a'), Player.player);
      expect(seatOf(['a', 'b'], 'b'), Player.opponent);
    });

    test('joueur hors de la salle : pas de place', () {
      expect(seatOf(['a', 'b'], 'c'), isNull);
    });

    test('la partie commence au joueur de la salle arrivé en premier', () {
      final state = onlineStartState(chkobbaOrderedDeck());
      expect(state.turn, Player.player);
      expect(state.round, 1);
    });
  });
}
