import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/fair_deal.dart';

void main() {
  group('engagement et révélation', () {
    test('une révélation correcte est acceptée', () {
      final commitment = commitmentFor('ana', 'a1b2');

      expect(verifyCommitment(commitment, 'ana', 'a1b2'), isTrue);
    });

    test('une graine changée après engagement est refusée', () {
      final commitment = commitmentFor('ana', 'a1b2');

      expect(verifyCommitment(commitment, 'ana', 'ffff'), isFalse);
    });

    test('un engagement ne vaut pas pour un autre joueur', () {
      final commitment = commitmentFor('ana', 'a1b2');

      expect(verifyCommitment(commitment, 'ben', 'a1b2'), isFalse);
    });

    test('graine aléatoire : 32 caractères hexadécimaux', () {
      final seed = newSeedHex(random: Random(1));

      expect(seed, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(newSeedHex(random: Random(2)), isNot(seed));
    });
  });

  group('cérémonie de donne', () {
    test('déroulement normal : engagements, révélations, mélange', () {
      final ceremony = DealCeremony(playerIds: ['ana', 'ben']);
      expect(ceremony.phase, DealPhase.commit);

      ceremony.commit('ana', commitmentFor('ana', 's1'));
      expect(ceremony.phase, DealPhase.commit);
      ceremony.commit('ben', commitmentFor('ben', 's2'));
      expect(ceremony.phase, DealPhase.reveal);

      ceremony.reveal('ana', 's1');
      ceremony.reveal('ben', 's2');
      expect(ceremony.phase, DealPhase.done);

      final deck = List.generate(52, (i) => i);
      final shuffled = ceremony.shuffleDeck(deck)..sort();
      expect(shuffled, deck);
    });

    test('révéler avant que tous aient engagé est refusé', () {
      final ceremony = DealCeremony(playerIds: ['ana', 'ben']);
      ceremony.commit('ana', commitmentFor('ana', 's1'));

      expect(() => ceremony.reveal('ana', 's1'), throwsStateError);
    });

    test('révélation qui ne correspond pas à l\'engagement refusée', () {
      final ceremony = DealCeremony(playerIds: ['ana']);
      ceremony.commit('ana', commitmentFor('ana', 's1'));

      expect(() => ceremony.reveal('ana', 'autre'), throwsStateError);
      expect(ceremony.phase, DealPhase.reveal);
    });

    test('double engagement refusé', () {
      final ceremony = DealCeremony(playerIds: ['ana', 'ben']);
      ceremony.commit('ana', commitmentFor('ana', 's1'));

      expect(
        () => ceremony.commit('ana', commitmentFor('ana', 's9')),
        throwsStateError,
      );
    });

    test('joueur inconnu refusé', () {
      final ceremony = DealCeremony(playerIds: ['ana']);

      expect(
        () => ceremony.commit('intrus', commitmentFor('intrus', 's1')),
        throwsArgumentError,
      );
    });

    test('mélange impossible avant la fin des révélations', () {
      final ceremony = DealCeremony(playerIds: ['ana', 'ben']);
      ceremony.commit('ana', commitmentFor('ana', 's1'));
      ceremony.commit('ben', commitmentFor('ben', 's2'));

      expect(() => ceremony.shuffleDeck([1, 2, 3]), throwsStateError);
    });
  });

  group('mélange', () {
    final deck = List.generate(52, (i) => i);

    test('mêmes graines, même donne, quel que soit l\'ordre', () {
      final a = fairShuffle(deck, {'ana': 's1', 'ben': 's2'});
      final b = fairShuffle(deck, {'ben': 's2', 'ana': 's1'});

      expect(a, b);
    });

    test('une graine différente change la donne', () {
      final a = fairShuffle(deck, {'ana': 's1', 'ben': 's2'});
      final b = fairShuffle(deck, {'ana': 's1', 'ben': 's3'});

      expect(a, isNot(equals(b)));
    });

    test('la donne reste une permutation des cartes', () {
      final shuffled = fairShuffle(deck, {'ana': 's1'})..sort();

      expect(shuffled, deck);
    });

    test('la liste d\'origine n\'est pas modifiée', () {
      final original = List.of(deck);
      fairShuffle(deck, {'ana': 's1'});

      expect(deck, original);
    });
  });

  group('arbitrage de l\'hôte', () {
    HostReferee makeReferee() {
      return HostReferee(
        hostId: 'ana',
        seatOrder: ['ana', 'ben'],
        hands: {
          'ana': ['c1', 'c2'],
          'ben': ['c3'],
        },
      );
    }

    test('coup valide accepté : carte retirée, tour suivant', () {
      final referee = makeReferee();

      final verdict = referee.validateMove('ana', 'c1');

      expect(verdict.accepted, isTrue);
      expect(verdict.reason, isNull);
      expect(referee.handOf('ana'), ['c2']);
      expect(referee.currentPlayer, 'ben');
    });

    test('coup hors tour refusé', () {
      final referee = makeReferee();

      final verdict = referee.validateMove('ben', 'c3');

      expect(verdict.accepted, isFalse);
      expect(verdict.reason, contains('tour'));
      expect(referee.handOf('ben'), ['c3']);
    });

    test('carte absente de la main refusée', () {
      final referee = makeReferee();

      final verdict = referee.validateMove('ana', 'c9');

      expect(verdict.accepted, isFalse);
      expect(verdict.reason, 'carte absente de la main');
    });

    test('joueur inconnu refusé', () {
      final referee = makeReferee();

      expect(referee.validateMove('intrus', 'c1').accepted, isFalse);
    });

    test('une carte ne peut pas être jouée deux fois', () {
      final referee = makeReferee();
      referee.validateMove('ana', 'c1');
      referee.validateMove('ben', 'c3');

      final verdict = referee.validateMove('ana', 'c1');

      expect(verdict.accepted, isFalse);
    });

    test('hôte absent de la partie refusé à la création', () {
      expect(
        () => HostReferee(
          hostId: 'zoe',
          seatOrder: ['ana', 'ben'],
          hands: {
            'ana': ['c1'],
            'ben': ['c2'],
          },
        ),
        throwsArgumentError,
      );
    });
  });
}
