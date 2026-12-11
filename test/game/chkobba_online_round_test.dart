import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_online.dart';
import 'package:kahwetne/game/common.dart';

/// Coups écrits dans la salle, sans réseau.
class _MemoryMoves implements MoveStore {
  final List<MoveRecord> moves = [];

  @override
  Future<void> append(MoveRecord move) async => moves.add(move);

  @override
  Stream<List<MoveRecord>> watchMoves() => const Stream.empty();
}

ChkobbaCard _card(Suit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

/// Dernier coup de la manche : il reste une carte au joueur, talon et main adverse vides.
/// Le joueur pose sa carte, la manche se termine.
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
      expect(onlineRoundSeed(deck), onlineRoundSeed(chkobbaOrderedDeck()));
      final reversed = deck.reversed.toList();
      expect(onlineRoundSeed(reversed), isNot(onlineRoundSeed(deck)));
    });

    test('manche suivante : 3 + 3 cartes, 30 au talon, donneur alterné', () {
      final finished = _lastCardState(scores: {
        Player.player: 4,
        Player.opponent: 2,
      }).copyWith(
        hands: {Player.player: <ChkobbaCard>[], Player.opponent: <ChkobbaCard>[]},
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

    test('même graine : même manche des deux côtés, graine différente : autre donne', () {
      final finished = _lastCardState();
      final a = onlineNextRound(finished, 7).toJson();
      final b = onlineNextRound(finished, 7).toJson();
      final c = onlineNextRound(finished, 8).toJson();
      expect(a, b);
      expect(c, isNot(a));
    });

    test('le dernier coup termine la manche et lance la suivante', () async {
      final store = _MemoryMoves();
      final match = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        state: _lastCardState(),
        roundSeed: 42,
      );
      final rejection = await match.play('deniers-1', const []);

      expect(rejection, isNull);
      expect(match.lastRound, isNotNull);
      expect(match.lastRound!.state.round, 1);
      expect(match.lastDealt, isTrue);
      expect(match.state.round, 2);
      expect(match.state.hands[Player.player]!.length, 3);
    });

    test('score cible atteint : fin de partie, pas de manche suivante', () async {
      final store = _MemoryMoves();
      final match = OnlineMatch(
        store: store,
        myUid: 'alice',
        seats: _seats,
        // Le joueur a déjà 10 points et gagne « Cartes » (+1) : 11 = cible.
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

    test('un appareil qui reçoit le dernier coup arrive au même état', () async {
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
  });
}
