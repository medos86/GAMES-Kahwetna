import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(Suit suit, int rank) {
  return ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');
}

/// Mains vides, paquet de 12 cartes : une redistribution est due.
ChkobbaState _emptyHandsState() {
  return ChkobbaState(
    targetScore: 11,
    deck: [
      for (var rank = 1; rank <= 12; rank++) _card(Suit.coupes, rank),
    ],
    hands: {Player.player: <ChkobbaCard>[], Player.opponent: <ChkobbaCard>[]},
    table: <ChkobbaCard>[],
    won: {Player.player: <ChkobbaCard>[], Player.opponent: <ChkobbaCard>[]},
    chkobbas: {Player.player: 0, Player.opponent: 0},
    scores: {Player.player: 0, Player.opponent: 0},
    lastCapturer: null,
    turn: Player.player,
    starter: Player.player,
    round: 1,
    winner: null,
  );
}

ChkobbaMoveResult _resultOf(ChkobbaState state) {
  return ChkobbaMoveResult(
    state: state,
    captured: const [],
    chkobba: false,
    haya: false,
  );
}

void main() {
  group('Donne solo et en ligne : même distribution', () {
    test('la redistribution en ligne donne les mêmes mains que le solo', () {
      final start = _emptyHandsState();

      final solo = dealHands(start);
      final online = dealIfHandsEmpty(start);

      expect(online.hands[Player.player], solo.hands[Player.player]);
      expect(online.hands[Player.opponent], solo.hands[Player.opponent]);
      expect(online.deck, solo.deck);
    });

    test('après un coup, la salle redistribue comme le solo', () {
      final start = _emptyHandsState();

      final solo = dealHands(start);
      final online = dealAfterMove(_resultOf(start));

      expect(online.state.hands[Player.player], solo.hands[Player.player]);
      expect(online.state.hands[Player.opponent], solo.hands[Player.opponent]);
      expect(online.state.deck, solo.deck);
    });

    test('pas de redistribution tant qu une main contient encore une carte', () {
      final start = _emptyHandsState().copyWith(
        hands: {
          Player.player: [_card(Suit.deniers, 1)],
          Player.opponent: <ChkobbaCard>[],
        },
      );

      final online = dealIfHandsEmpty(start);

      expect(identical(online, start), isTrue);
    });

    test('une redistribution déjà faite n est pas refaite (pas de double donne)', () {
      final start = _emptyHandsState();

      final once = dealIfHandsEmpty(start);
      final twice = dealIfHandsEmpty(once);

      expect(identical(twice, once), isTrue);
      expect(twice.deck, once.deck);
    });

    test('un paquet vide ne déclenche pas de redistribution', () {
      final start = _emptyHandsState().copyWith(deck: <ChkobbaCard>[]);

      final online = dealIfHandsEmpty(start);

      expect(identical(online, start), isTrue);
    });
  });
}
