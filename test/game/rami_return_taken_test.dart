// Remise de la carte prise à la défausse : impossible dès qu'un paquet a été déposé ce tour
// (paquet posé ou mise min d'ouverture). Tant que rien n'est déposé, elle peut être remise.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiState afterTaking({
  List<String> turnMeldIds = const [],
  int turnOpenMin = 0,
  List<Meld> table = const [],
}) {
  final taken = c(Suit.deniers, 2, 'top');
  return dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0).copyWith(
    phase: RamiPhase.play,
    turn: 0,
    hands: [
      [taken, c(Suit.epees, 3, 'a'), c(Suit.coupes, 5, 'b')],
      [],
      [],
      [],
    ],
    discard: const [],
    opened: [false, false, false, false],
    table: table,
    staged: const [],
    takenId: 'top',
    firstTour: false,
    turnMeldIds: turnMeldIds,
    turnOpenMin: turnOpenMin,
  );
}

void main() {
  group('remise de la carte prise', () {
    test('possible tant qu aucun paquet n a été déposé ce tour', () {
      final state = afterTaking();
      expect(canReturnTakenCard(state), isTrue);
      final returned = returnTaken(state);
      expect(returned.takenId, isNull);
      expect(returned.discard.last.id, 'top');
      expect(returned.hands[0].any((card) => card.id == 'top'), isFalse);
    });

    test('refusée après un paquet posé ce tour', () {
      final state = afterTaking(turnMeldIds: const ['m2']);
      expect(canReturnTakenCard(state), isFalse);
      final same = returnTaken(state);
      expect(same.takenId, 'top');
      expect(same.hands[0].any((card) => card.id == 'top'), isTrue);
      expect(same.discard, isEmpty);
    });

    test('refusée après la mise min d ouverture de ce tour', () {
      final state = afterTaking(turnOpenMin: 51);
      expect(canReturnTakenCard(state), isFalse);
      expect(returnTaken(state).takenId, 'top');
    });

    test('refusée si un paquet est en attente de validation', () {
      final state = afterTaking().copyWith(
        staged: [Meld(id: 's1', cards: [c(Suit.epees, 7, 'x7')])],
      );
      expect(canReturnTakenCard(state), isFalse);
    });
  });
}
