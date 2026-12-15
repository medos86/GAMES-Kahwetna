import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_online.dart';
import 'package:kahwetne/game/common.dart';

/// Coups écrits dans la salle, sans réseau.
class _MemoryMoves implements MoveStore {
  final List<MoveRecord> moves = [];

  @override
  Future<void> append(MoveRecord move) async {
    moves.add(move);
  }

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) => const Stream.empty();
}

ChkobbaCard _card(Suit suit, int rank) {
  return ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');
}

/// Dernier coup de la manche : le joueur a une carte, talon et main adverse vides.
ChkobbaState _lastCardState({
  int targetScore = 11,
  Map<Player, int>? scores,
  List<ChkobbaCard> wonByPlayer = const [],
}) {
  return ChkobbaState(
    targetScore: targetScore,
    deck: <ChkobbaCard>[],
    hands: {
      Player.player: [_card(Suit.deniers, 1)],
      Player.opponent: <ChkobbaCard>[],
    },
    table: <ChkobbaCard>[],
    won: {
      Player.player: wonByPlayer,
      Player.opponent: <ChkobbaCard>[],
    },
    chkobbas: {Player.player: 0, Player.opponent: 0},
    scores: scores ?? {Player.player: 0, Player.opponent: 0},
    lastCapturer: null,
    turn: Player.player,
    starter: Player.player,
    round: 1,
    winner: null,
  );
}

const _seats = {'alice': Player.player, 'bob': Player.opponent};

void main() {
  group('Chkobba en ligne : fin de manche dans la salle (#1614)', () {
    test('la graine ne dépend que du paquet agréé, dans son ordre', () {
      final deck = chkobbaOrderedDeck();
      final reversed = deck.reversed.toList();

      expect(onlineRoundSeed(deck), onlineRoundSeed(chkobbaOrderedDeck()));
      expect(onlineRoundSeed(reversed), isNot(onlineRoundSeed(deck)));
    });

    test('manche suivante : 3 + 3 cartes, 30 au talon, donneur alterné', () {
      final finished = _lastCardState(
        scores: {Player.player: 4, Player.opponent: 2},
      );

      final next = onlineNextRound(finished, 7);

      expect(next.round, 2);
      expect(next.hands[Player.player]!.length, 3);
      expect(next.hands[Player.opponent]!.length, 3);
      expect(next.table.length, 4);
      expect(next.deck.length, 30);
      expect(next.starter, Player.opponent);
      expect(next.turn, Player.opponent);
      expect(next.scores[Player.player], 4);
      expect(next.scores[Player.opponent], 2);
    });

    test('même graine : même manche ; autre graine : autre donne', () {
      final finished = _lastCardState();

      final same = onlineNextRound(finished, 7).toJson();
      final again = onlineNextRound(finished, 7).toJson();
      final other = onlineNextRound(finished, 8).toJson();

      expect(again, same);
      expect(other, isNot(same));
    });

    test('le dernier coup finit la manche, sans donne', () async {
      final match = OnlineMatch(
        store: _MemoryMoves(),
        myUid: 'alice',
        seats: _seats,
        state: _lastCardState(),
        roundSeed: 42,
      );

      final rejection = await match.play('deniers-1', const []);

      expect(rejection, isNull);
      expect(match.lastRound, isNotNull);
      expect(match.lastRound!.state.round, 1);
      // La suivante attend les accords des deux joueurs (#1844).
      expect(match.awaitingNextRound, isTrue);
      expect(match.lastDealt, isFalse);
      expect(match.state.round, 1);
      expect(match.state.hands[Player.player]!, isEmpty);
    });

    test('la manche suivante part au moment où on la distribue', () async {
      final match = OnlineMatch(
        store: _MemoryMoves(),
        myUid: 'alice',
        seats: _seats,
        state: _lastCardState(),
        roundSeed: 42,
      );
      await match.play('deniers-1', const []);

      expect(match.advanceRound(), isTrue);

      expect(match.awaitingNextRound, isFalse);
      expect(match.state.round, 2);
      expect(match.state.hands[Player.player]!.length, 3);
      expect(match.advanceRound(), isFalse);
    });

    test('score cible atteint : fin de partie, sans manche suivante', () async {
      final match = OnlineMatch(
        store: _MemoryMoves(),
        myUid: 'alice',
        seats: _seats,
        // Le joueur a 10 points et gagne « Cartes » (+1) : 11 = cible.
        state: _lastCardState(
          scores: {Player.player: 10, Player.opponent: 0},
          wonByPlayer: [_card(Suit.coupes, 2), _card(Suit.epees, 3)],
        ),
        roundSeed: 42,
      );

      await match.play('deniers-1', const []);

      expect(match.lastRound, isNotNull);
      expect(match.state.winner, Player.player);
      expect(match.state.round, 1);
      expect(match.lastDealt, isFalse);
    });

    test('l\'autre appareil arrive au même état', () async {
      final store = _MemoryMoves();
      final start = _lastCardState();
      final alice = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        state: start,
        roundSeed: 42,
      );
      final bob = OnlineMatch(
        store: store,
        myUid: 'bob',
        seats: _seats,
        state: start,
        roundSeed: 42,
      );

      await alice.play('deniers-1', const []);
      bob.receive(store.moves);

      expect(bob.lastRound, isNotNull);
      expect(bob.state.toJson(), alice.state.toJson());
    });

    test('un coup reçu lance la manche suivante (#1844)', () async {
      final store = _MemoryMoves();
      final start = _lastCardState();
      final alice = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        state: start,
        roundSeed: 42,
      );
      final bob = OnlineMatch(
        store: store,
        myUid: 'bob',
        seats: _seats,
        state: start,
        roundSeed: 42,
      );
      var alicePlayedNewRound = false;
      alice.onRoundAdvanced = () => alicePlayedNewRound = true;

      await alice.play('deniers-1', const []);
      bob.receive(store.moves);
      // Bob accepte la fin de manche, la donne part, et il joue en premier.
      expect(bob.advanceRound(), isTrue);
      final cardId = bob.state.hands[Player.opponent]!.first.id;
      await bob.play(cardId, const []);

      // Alice n'a pas encore accepté : le coup de Bob suffit à lancer la manche chez elle.
      alice.receive(store.moves);

      expect(alicePlayedNewRound, isTrue);
      expect(alice.awaitingNextRound, isFalse);
      expect(alice.state.toJson(), bob.state.toJson());
    });
  });
}
