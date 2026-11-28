// Mise min (#1094) : après reprise d'un joker et pose d'un nouveau paquet, tous les paquets
// posés pendant le tour (et encore à moi) doivent compter dans la mise min suivante.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(RamiSuit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

void main() {
  test('mise min : tous mes paquets du tour comptent après reprise de joker (#1094)', () {
    final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
    final queens = [
      c(RamiSuit.epees, 12, 'qs'),
      c(RamiSuit.coupes, 12, 'qh'),
      c(RamiSuit.deniers, 12, 'qd'),
    ];
    final fives = [
      c(RamiSuit.epees, 5, 'fs'),
      c(RamiSuit.coupes, 5, 'fh'),
      c(RamiSuit.batons, 5, 'fc'),
    ];
    final eights = [
      c(RamiSuit.epees, 8, '8s'),
      c(RamiSuit.coupes, 8, '8h'),
      c(RamiSuit.batons, 8, '8c'),
    ];
    final state = base.copyWith(
      phase: RamiPhase.play,
      turn: 0,
      firstTour: false,
      staged: const [],
      opened: [true, false, false, false],
      lastOpening: 60,
      turnOpenMin: 61,
      hands: [
        [c(RamiSuit.deniers, 13, 'kd'), ...eights, c(RamiSuit.deniers, 2, 'x')],
        [],
        [],
        [],
      ],
      table: [
        Meld(id: 'M1', cards: queens, owner: 0),
        Meld(id: 'M2', cards: fives, owner: 0),
        // Paquet d'un autre joueur contenant un joker (4 rois avec joker).
        Meld(
          id: 'J',
          cards: [
            c(RamiSuit.epees, 13, 'ks'),
            c(RamiSuit.coupes, 13, 'kh'),
            c(RamiSuit.batons, 13, 'kc'),
            joker('joker-0'),
          ],
          owner: 1,
        ),
      ],
      turnMeldIds: const ['M1', 'M2'],
    );

    // 1. Reprise du joker sur le paquet adverse avec le roi de deniers.
    final tookJoker = takeJoker(state, 'kd', 'J');
    expect(identical(tookJoker, state), isFalse, reason: 'la reprise doit réussir');

    // 2. Pose d'un nouveau paquet (3 huit).
    final posed = poseMeld(tookJoker, ['8s', '8h', '8c']);
    expect(posed.turnMeldIds, containsAll(['M1', 'M2']));
    expect(posed.turnMeldIds.length, 3);

    // 3. Fin de tour : 30 (dames) + 15 (cinq) + 24 (huit) = 69.
    final done = discardCard(posed, 'x');
    expect(done.lastOpening, 69);
    expect(minOpening(done), 70);
  });
}
