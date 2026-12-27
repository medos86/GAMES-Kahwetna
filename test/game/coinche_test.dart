// Tests unitaires de lib/game/coinche.dart (guide §6.1, Coinche).
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/coinche.dart';

CoincheCard card(Suit suit, CoincheRank rank) =>
    CoincheCard(suit: suit, rank: rank, id: '${suit.name}-${rank.label}');

/// Construit une manche précise, sans tirage aléatoire.
RoundState makeRound({
  Seat dealer = Seat.east,
  CoinchePhase phase = CoinchePhase.bidding,
  Map<Seat, List<CoincheCard>>? hands,
  Seat? turn,
  Contract? contract,
  int passes = 0,
  List<Play> trick = const [],
  int tricksPlayed = 0,
  Map<Team, int>? tricksWon,
  Map<Team, int>? pointsWon,
  Seat? lastWinner,
  Team? belote,
  List<Play> lastTrick = const [],
}) {
  return RoundState(
    dealer: dealer,
    phase: phase,
    hands: hands ?? {for (final s in Seat.values) s: <CoincheCard>[]},
    turn: turn ?? nextSeat(dealer),
    calls: const {},
    contract: contract,
    passes: passes,
    trick: trick,
    tricksPlayed: tricksPlayed,
    tricksWon: tricksWon ?? {Team.ns: 0, Team.ew: 0},
    pointsWon: pointsWon ?? {Team.ns: 0, Team.ew: 0},
    lastWinner: lastWinner,
    belote: belote,
    lastTrick: lastTrick,
  );
}

void main() {
  group('donne et sièges', () {
    test('dealRound distribue 8 cartes par siège, sans doublon', () {
      final round = dealRound(Seat.east, () => 0.5);
      for (final seat in Seat.values) {
        expect(round.hands[seat], hasLength(handSize));
      }
      final ids = round.hands.values.expand((h) => h).map((c) => c.id).toSet();
      expect(ids, hasLength(32));
      expect(
        round.turn,
        Seat.south,
      ); // premier annonceur = siège après le donneur
    });

    test('teamOf : sud et nord forment une équipe, ouest et est l\'autre', () {
      expect(teamOf(Seat.south), Team.ns);
      expect(teamOf(Seat.north), Team.ns);
      expect(teamOf(Seat.west), Team.ew);
      expect(teamOf(Seat.east), Team.ew);
    });
  });

  group('enchères', () {
    test('une enchère invalide renvoie l\'instance reçue', () {
      final round = makeRound(); // donneur est : premier annonceur sud
      expect(
        identical(
          placeBid(round, Seat.south, const ValueBid(70, Suit.deniers)),
          round,
        ),
        isTrue,
      );
      expect(
        identical(
          placeBid(round, Seat.south, const ValueBid(85, Suit.deniers)),
          round,
        ),
        isTrue,
      );
      expect(
        identical(
          placeBid(round, Seat.south, const ValueBid(170, Suit.deniers)),
          round,
        ),
        isTrue,
      );
    });

    test('jouer hors de son tour renvoie l\'instance reçue', () {
      final round = makeRound();
      expect(
        identical(placeBid(round, Seat.west, const PassBid()), round),
        isTrue,
      );
    });

    test('quatre passes sans contrat : nouvelle donne (redeal)', () {
      var round = makeRound();
      for (final seat in [Seat.south, Seat.west, Seat.north]) {
        round = placeBid(round, seat, const PassBid());
      }
      expect(round.phase, CoinchePhase.bidding);
      round = placeBid(round, Seat.east, const PassBid());
      expect(round.phase, CoinchePhase.redeal);
      expect(round.turn, isNull);
    });

    test(
        'trois passes après un contrat : phase de jeu, premier joueur = siège après le donneur',
        () {
      var round = makeRound();
      round = placeBid(
        round,
        Seat.south,
        const ValueBid(90, Suit.deniers),
      );
      round = placeBid(round, Seat.west, const PassBid());
      round = placeBid(round, Seat.north, const PassBid());
      round = placeBid(round, Seat.east, const PassBid());
      expect(round.phase, CoinchePhase.playing);
      expect(round.turn, Seat.south);
      expect(round.contract?.seat, Seat.south);
    });

    test(
      'un coéquipier du preneur ne peut pas contrer ; un adversaire le peut',
      () {
        var round = makeRound();
        round = placeBid(
          round,
          Seat.south,
          const ValueBid(90, Suit.deniers),
        );
        round = placeBid(round, Seat.west, const PassBid());
        // Nord est dans l'équipe du preneur : contre refusé.
        expect(
          identical(placeBid(round, Seat.north, const ContreBid()), round),
          isTrue,
        );
        // Est est dans l'autre équipe : contre accepté.
        final next = placeBid(round, Seat.north, const PassBid());
        final contred = placeBid(next, Seat.east, const ContreBid());
        expect(contred.contract?.multiplier, 2);
        expect(contred.turn, Seat.south);
      },
    );

    test('chooseBid passe avec une main sans force', () {
      final weak = [
        for (final r in [CoincheRank.seven, CoincheRank.eight])
          card(Suit.epees, r),
      ];
      final round = makeRound(hands: {Seat.south: weak});
      expect(chooseBid(round, Seat.south), isA<PassBid>());
    });
  });

  group('jeu de la carte', () {
    final playingContract = const Contract(
      seat: Seat.north,
      value: 80,
      mode: Suit.coupes,
      multiplier: 1,
    );

    test('il faut fournir la couleur demandée', () {
      final south = [
        card(Suit.epees, CoincheRank.seven),
        card(Suit.batons, CoincheRank.ace),
        card(Suit.coupes, CoincheRank.eight),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        contract: playingContract,
        hands: {Seat.south: south},
        trick: [
          Play(seat: Seat.west, card: card(Suit.epees, CoincheRank.ten)),
        ],
      );
      expect(legalCards(round, Seat.south).map((c) => c.id).toList(), [
        'epees-7',
      ]);
    });

    test('sans la couleur, il faut couper avec un atout', () {
      final south = [
        card(Suit.coupes, CoincheRank.seven),
        card(Suit.batons, CoincheRank.ace),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        contract: playingContract,
        hands: {Seat.south: south},
        trick: [
          Play(seat: Seat.west, card: card(Suit.epees, CoincheRank.ace)),
        ],
      );
      expect(legalCards(round, Seat.south).map((c) => c.id).toList(), [
        'coupes-7',
      ]);
    });

    test('si le partenaire est maître, aucune obligation de couper', () {
      final south = [
        card(Suit.coupes, CoincheRank.seven),
        card(Suit.batons, CoincheRank.ace),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        contract: playingContract,
        hands: {Seat.south: south},
        trick: [
          Play(
            seat: Seat.west,
            card: card(Suit.epees, CoincheRank.seven),
          ),
          Play(
            seat: Seat.north,
            card: card(Suit.epees, CoincheRank.ace),
          ),
        ],
      );
      expect(legalCards(round, Seat.south).map((c) => c.id).toList(), [
        'coupes-7',
        'batons-A',
      ]);
    });

    test('à l\'atout, il faut monter si possible', () {
      final south = [
        card(Suit.coupes, CoincheRank.seven),
        card(Suit.coupes, CoincheRank.nine),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        contract: playingContract,
        hands: {Seat.south: south},
        trick: [
          Play(
            seat: Seat.west,
            card: card(Suit.coupes, CoincheRank.eight),
          ),
          Play(
            seat: Seat.east,
            card: card(Suit.coupes, CoincheRank.seven),
          ),
        ],
      );
      expect(legalCards(round, Seat.south).map((c) => c.id).toList(), [
        'coupes-9',
      ]);
    });

    test('roi et dame d\'atout dans la même main : belote pour l\'équipe', () {
      final south = [
        card(Suit.coupes, CoincheRank.roi),
        card(Suit.coupes, CoincheRank.dame),
        card(Suit.batons, CoincheRank.ace),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        contract: const Contract(
          seat: Seat.west,
          value: 80,
          mode: Suit.coupes,
          multiplier: 1,
        ),
        hands: {Seat.south: south},
      );
      final next = playCard(round, Seat.south, 'coupes-R');
      expect(next.belote, Team.ns);
      expect(next.turn, Seat.west);
      expect(next.hands[Seat.south], hasLength(2));
      // Un joueur hors tour ne peut pas jouer.
      expect(identical(playCard(round, Seat.west, 'coupes-R'), round), isTrue);
    });
  });

  group('score', () {
    test('capot : 250 points pour l\'attaque (dix de der compris)', () {
      final round = makeRound(
        phase: CoinchePhase.done,
        contract: const Contract(
          seat: Seat.south,
          value: 80,
          mode: Suit.deniers,
          multiplier: 1,
        ),
        tricksPlayed: handSize,
        tricksWon: {Team.ns: handSize, Team.ew: 0},
        lastWinner: Seat.south,
      );
      final result = scoreRound(round)!;
      expect(result.capot, isTrue);
      expect(result.made, isTrue);
      expect(result.points[Team.ns], capotPoints);
      expect(result.awarded[Team.ns], capotPoints + 80);
      expect(result.awarded[Team.ew], 0);
    });

    test(
      'chute contrée avec belote : la défense reçoit (160 + valeur) × 2 + belote',
      () {
        final round = makeRound(
          phase: CoinchePhase.done,
          contract: const Contract(
            seat: Seat.south,
            value: 100,
            mode: Suit.deniers,
            multiplier: 2,
          ),
          tricksPlayed: handSize,
          tricksWon: {Team.ns: 3, Team.ew: 5},
          pointsWon: {Team.ns: 40, Team.ew: 122},
          lastWinner: Seat.east,
          belote: Team.ew,
        );
        final result = scoreRound(round)!;
        expect(result.made, isFalse);
        expect(result.capot, isFalse);
        expect(result.awarded[Team.ew],
            (roundedCardPoints + 100) * 2 + belotePoints);
        expect(result.awarded[Team.ns], 0);
      },
    );

    test('scoreRound renvoie null tant que la manche n\'est pas finie', () {
      final round = makeRound(
        phase: CoinchePhase.playing,
        contract: const Contract(
          seat: Seat.south,
          value: 80,
          mode: Suit.deniers,
          multiplier: 1,
        ),
      );
      expect(scoreRound(round), isNull);
    });

    test('applyRound ajoute les points et passe à la manche suivante', () {
      final match = newMatch(1000);
      final result = CoincheRoundResult(
        contract: const Contract(
          seat: Seat.south,
          value: 80,
          mode: Suit.deniers,
          multiplier: 1,
        ),
        made: true,
        capot: false,
        points: {Team.ns: 90, Team.ew: 72},
        awarded: {Team.ns: 170, Team.ew: 72},
      );
      final next = applyRound(match, result);
      expect(next.scores[Team.ns], 170);
      expect(next.scores[Team.ew], 72);
      expect(next.round, 2);
      expect(next.winner, isNull);
    });

    test('applyRound garde les points de chaque manche (#1780)', () {
      const contract = Contract(
        seat: Seat.south,
        value: 80,
        mode: Suit.deniers,
        multiplier: 1,
      );
      final first = applyRound(
        newMatch(1000),
        const CoincheRoundResult(
          contract: contract,
          made: true,
          capot: false,
          points: {Team.ns: 90, Team.ew: 72},
          awarded: {Team.ns: 170, Team.ew: 72},
        ),
      );
      final second = applyRound(
        first,
        const CoincheRoundResult(
          contract: contract,
          made: false,
          capot: false,
          points: {Team.ns: 60, Team.ew: 102},
          awarded: {Team.ns: 0, Team.ew: 162},
        ),
      );
      expect(second.roundHistory, [
        {Team.ns: 170, Team.ew: 72},
        {Team.ns: 0, Team.ew: 162},
      ]);
      expect(second.scores[Team.ew], 234);
    });
  });

  group('sérialisation de la partie (#1780)', () {
    test('l\'historique des manches survit au JSON', () {
      final match = applyRound(
        newMatch(1000),
        const CoincheRoundResult(
          contract: Contract(
            seat: Seat.south,
            value: 80,
            mode: Suit.deniers,
            multiplier: 1,
          ),
          made: true,
          capot: false,
          points: {Team.ns: 90, Team.ew: 72},
          awarded: {Team.ns: 170, Team.ew: 72},
        ),
      );
      final restored = CoincheMatch.fromJson(
        jsonDecode(jsonEncode(match.toJson())) as Map<String, dynamic>,
      );
      expect(restored.roundHistory, match.roundHistory);
    });
  });

  group('sérialisation', () {
    test('RoundState : toJson puis fromJson redonne le même JSON', () {
      final round = dealRound(Seat.east, math.Random(7).nextDouble);
      final json = round.toJson();
      final decoded = jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
      expect(RoundState.fromJson(decoded).toJson(), equals(json));
    });
  });

  group('niveaux de l\'IA', () {
    final contract = const Contract(
      seat: Seat.north,
      value: 80,
      mode: Suit.coupes,
      multiplier: 1,
    );
    // Le partenaire (nord) tient le pli avec l'as de bâton, sud doit jouer.
    final partnerWinning = [
      Play(seat: Seat.west, card: card(Suit.batons, CoincheRank.seven)),
      Play(seat: Seat.north, card: card(Suit.batons, CoincheRank.ace)),
      Play(seat: Seat.east, card: card(Suit.batons, CoincheRank.roi)),
    ];
    final south = [
      card(Suit.batons, CoincheRank.ten),
      card(Suit.batons, CoincheRank.nine),
    ];

    test('difficile donne la carte la plus chère à son partenaire', () {
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        contract: contract,
        hands: {Seat.south: south},
        trick: partnerWinning,
      );
      expect(
        chooseCard(round, Seat.south, false, null, AiLevel.difficile),
        card(Suit.batons, CoincheRank.ten).id,
      );
      expect(
        chooseCard(round, Seat.south, false, null, AiLevel.moyen),
        card(Suit.batons, CoincheRank.nine).id,
      );
    });

    test('facile passe une annonce que le moyen accepte', () {
      // Valet 20 + neuf 14 + dix 10 = 44 : entre le seuil moyen (36) et le seuil facile (46).
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.ten),
      ];
      final round = makeRound(hands: {Seat.south: hand});
      expect(
        chooseBid(round, Seat.south, AiLevel.moyen),
        isA<ValueBid>(),
      );
      expect(
        chooseBid(round, Seat.south, AiLevel.facile),
        isA<PassBid>(),
      );
    });

    test('ne surenchérit pas au-delà de la force de la main (#730)', () {
      // Force 44 : valeur justifiée 90. Adversaire à 150 : minimum requis 160.
      // Avant le correctif, l'IA annonçait 160 sans les moyens.
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.ten),
      ];
      final round = makeRound(
        hands: {Seat.south: hand},
        contract: Contract(
          seat: Seat.west,
          value: 150,
          mode: Suit.coupes,
          multiplier: 1,
        ),
      );
      expect(
        chooseBid(round, Seat.south, AiLevel.moyen),
        isA<PassBid>(),
      );
    });

    test('surenchère quand la force de la main justifie le minimum (#730)', () {
      // Même main face à un contrat de 90 : minimum 100, valeur justifiée 100.
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.ten),
      ];
      final round = makeRound(
        hands: {Seat.south: hand},
        contract: Contract(
          seat: Seat.west,
          value: 90,
          mode: Suit.coupes,
          multiplier: 1,
        ),
      );
      final action = chooseBid(round, Seat.south, AiLevel.moyen);
      expect(action, isA<ValueBid>());
      expect((action as ValueBid).value, 100);
    });

    test('difficile annonce avec une force de 32 (moyen passe, #730)', () {
      // Valet 20 + neuf 14 + sept 0 = 34 à trois atouts : entre le seuil difficile (32)
      // et le seuil moyen (36). Pas de contrat : la valeur justifiée est 90.
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.seven),
      ];
      final round = makeRound(hands: {Seat.south: hand});
      expect(
        chooseBid(round, Seat.south, AiLevel.moyen),
        isA<PassBid>(),
      );
      final action = chooseBid(round, Seat.south, AiLevel.difficile);
      expect(action, isA<ValueBid>());
      expect((action as ValueBid).value, 90);
    });
  });

  group('contre et surcoinche (#1455)', () {
    final weak = [
      card(Suit.coupes, CoincheRank.seven),
      card(Suit.coupes, CoincheRank.eight),
    ];
    final mid = [
      card(Suit.coupes, CoincheRank.nine),
      card(Suit.coupes, CoincheRank.ten),
      card(Suit.coupes, CoincheRank.roi),
    ];
    final rich = [
      card(Suit.coupes, CoincheRank.valet),
      card(Suit.coupes, CoincheRank.nine),
      card(Suit.coupes, CoincheRank.ten),
    ];
    Contract contractOf(int value, {int multiplier = 1}) => Contract(
          seat: Seat.west,
          value: value,
          mode: Suit.coupes,
          multiplier: multiplier,
        );

    test('contre un contrat de 100 avec une main pauvre en points', () {
      final round = makeRound(
        hands: {Seat.south: weak},
        contract: contractOf(100),
      );
      expect(chooseCounterBid(round, Seat.south), isA<ContreBid>());
    });

    test('pas de contre sur un contrat sous 100', () {
      final round = makeRound(
        hands: {Seat.south: weak},
        contract: contractOf(90),
      );
      expect(chooseCounterBid(round, Seat.south), isA<PassBid>());
    });

    test('pas de contre avec une main riche en points', () {
      final round = makeRound(
        hands: {Seat.south: rich},
        contract: contractOf(100),
      );
      expect(chooseCounterBid(round, Seat.south), isA<PassBid>());
    });

    test('difficile contre moins souvent que moyen', () {
      final round = makeRound(
        hands: {Seat.south: mid},
        contract: contractOf(100),
      );
      expect(
        chooseCounterBid(round, Seat.south, AiLevel.moyen),
        isA<ContreBid>(),
      );
      expect(
        chooseCounterBid(round, Seat.south, AiLevel.difficile),
        isA<PassBid>(),
      );
    });

    test('pas de contre sans contrat', () {
      final round = makeRound(hands: {Seat.south: weak});
      expect(chooseCounterBid(round, Seat.south), isA<PassBid>());
    });

    test('surcoinche quand notre équipe est coinchée et tient ses atouts', () {
      final strong = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.ace),
      ];
      final round = makeRound(
        hands: {Seat.east: strong},
        contract: Contract(
          seat: Seat.west,
          value: 100,
          mode: Suit.coupes,
          multiplier: 2,
        ),
      );
      expect(chooseCounterBid(round, Seat.east), isA<SurcoincheBid>());
    });

    test('pas de surcoinche avec une main faible en atouts', () {
      final round = makeRound(
        hands: {Seat.east: weak},
        contract: contractOf(100, multiplier: 2),
      );
      expect(chooseCounterBid(round, Seat.east), isA<PassBid>());
    });
  });

  group('impasses et entame à carte seule (#1458)', () {
    final contract = Contract(
      seat: Seat.west,
      value: 100,
      mode: Suit.coupes,
      multiplier: 1,
    );

    test("difficile joue le roi quand l'as n'est ni joué ni en main", () {
      final roi = card(Suit.epees, CoincheRank.roi);
      final hand = [roi, card(Suit.batons, CoincheRank.ten)];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: contract,
      );
      final level = AiLevel.difficile;
      final move = chooseCard(round, Seat.south, false, null, level);
      expect(move, roi.id);
    });

    test('difficile entame la carte seule d\'une couleur si il a un atout', () {
      final hand = [
        card(Suit.batons, CoincheRank.dame),
        card(Suit.epees, CoincheRank.ace),
        card(Suit.epees, CoincheRank.ten),
        card(Suit.coupes, CoincheRank.seven),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: contract,
      );
      final level = AiLevel.difficile;
      final move = chooseCard(round, Seat.south, false, null, level);
      expect(move, card(Suit.batons, CoincheRank.dame).id);
    });

    test("moyen garde l'heuristique habituelle (pas d'impasse)", () {
      final roi = card(Suit.epees, CoincheRank.roi);
      final ten = card(Suit.batons, CoincheRank.ten);
      final hand = [roi, ten];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: contract,
      );
      final level = AiLevel.moyen;
      final move = chooseCard(round, Seat.south, false, null, level);
      expect(move, ten.id);
    });
  });

  group('profils de bot (#1459)', () {
    test('prudent passe là où un bot équilibré annonce', () {
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.roi),
      ];
      final round = makeRound(hands: {Seat.south: hand});
      final equilibre = chooseBid(round, Seat.south, AiLevel.moyen);
      final prudent = chooseBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.prudent,
      );
      expect(equilibre, isA<ValueBid>());
      expect(prudent, isA<PassBid>());
    });

    test('risque annonce là où un bot équilibré passe', () {
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.seven),
      ];
      final round = makeRound(hands: {Seat.south: hand});
      final equilibre = chooseBid(round, Seat.south, AiLevel.moyen);
      final risque = chooseBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.risque,
      );
      expect(equilibre, isA<PassBid>());
      expect(risque, isA<ValueBid>());
    });

    test('risque coinche une main de 34 points, un bot équilibré non', () {
      final hand = [
        card(Suit.coupes, CoincheRank.valet),
        card(Suit.coupes, CoincheRank.roi),
        card(Suit.coupes, CoincheRank.ten),
      ];
      final round = makeRound(
        hands: {Seat.south: hand},
        contract: Contract(
          seat: Seat.west,
          value: 100,
          mode: Suit.coupes,
          multiplier: 1,
        ),
      );
      final equilibre = chooseCounterBid(round, Seat.south);
      final risque = chooseCounterBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.risque,
      );
      expect(equilibre, isA<PassBid>());
      expect(risque, isA<ContreBid>());
    });

    test('prudent ne coinche pas une main de 28 points', () {
      final hand = [
        card(Suit.coupes, CoincheRank.nine),
        card(Suit.coupes, CoincheRank.ten),
        card(Suit.coupes, CoincheRank.roi),
      ];
      final round = makeRound(
        hands: {Seat.south: hand},
        contract: Contract(
          seat: Seat.west,
          value: 100,
          mode: Suit.coupes,
          multiplier: 1,
        ),
      );
      final equilibre = chooseCounterBid(round, Seat.south);
      final prudent = chooseCounterBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.prudent,
      );
      expect(equilibre, isA<ContreBid>());
      expect(prudent, isA<PassBid>());
    });
  });

  group('bluff du bluffeur (#1460)', () {
    final weak = [
      card(Suit.coupes, CoincheRank.valet),
      card(Suit.coupes, CoincheRank.ten),
    ];

    test('le bluffeur ouvre au minimum avec une main un peu faible', () {
      final round = makeRound(hands: {Seat.south: weak});
      final action = chooseBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.bluffeur,
        () => 0.0,
      );
      expect(action, isA<ValueBid>());
      expect((action as ValueBid).value, minBid);
    });

    test('le bluffeur passe quand le tirage ne tombe pas dans le bluff', () {
      final round = makeRound(hands: {Seat.south: weak});
      final action = chooseBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.bluffeur,
        () => 0.99,
      );
      expect(action, isA<PassBid>());
    });

    test('un bot équilibré ne bluffe jamais', () {
      final round = makeRound(hands: {Seat.south: weak});
      final action = chooseBid(
        round,
        Seat.south,
        AiLevel.moyen,
        CoincheProfile.equilibre,
        () => 0.0,
      );
      expect(action, isA<PassBid>());
    });
  });

  group('annonces (#1456)', () {
    test('suite de trois cartes de même couleur : tierce, 20 points', () {
      final hand = [
        card(Suit.coupes, CoincheRank.seven),
        card(Suit.coupes, CoincheRank.eight),
        card(Suit.coupes, CoincheRank.nine),
      ];
      expect(annonceValue(hand), 20);
    });

    test('suite de quatre et de cinq cartes : 50 puis 100 points', () {
      final four = [
        card(Suit.epees, CoincheRank.ten),
        card(Suit.epees, CoincheRank.valet),
        card(Suit.epees, CoincheRank.dame),
        card(Suit.epees, CoincheRank.roi),
      ];
      final five = [...four, card(Suit.epees, CoincheRank.ace)];
      expect(annonceValue(four), 50);
      expect(annonceValue(five), 100);
    });

    test('carré de valets : 200 points, carré de 9 : 150, autre : 100', () {
      final valets = [
        for (final s in Suit.values) card(s, CoincheRank.valet),
      ];
      final neufs = [
        for (final s in Suit.values) card(s, CoincheRank.nine),
      ];
      final rois = [
        for (final s in Suit.values) card(s, CoincheRank.roi),
      ];
      expect(annonceValue(valets), 200);
      expect(annonceValue(neufs), 150);
      expect(annonceValue(rois), 100);
    });

    test('main sans suite ni carré : aucune annonce', () {
      final hand = [
        card(Suit.coupes, CoincheRank.seven),
        card(Suit.epees, CoincheRank.eight),
      ];
      expect(annonceValue(hand), 0);
    });

    test('declareAnnonce ajoute à l\'équipe une seule fois par siège', () {
      final hand = [
        card(Suit.coupes, CoincheRank.seven),
        card(Suit.coupes, CoincheRank.eight),
        card(Suit.coupes, CoincheRank.nine),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: Contract(
          seat: Seat.west,
          value: 80,
          mode: Suit.coupes,
          multiplier: 1,
        ),
      );
      final once = declareAnnonce(round, Seat.south);
      final twice = declareAnnonce(once, Seat.south);
      expect(once.annonces[Team.ns], 20);
      expect(identical(twice, once), isTrue);
    });

    test('une annonce compte pour réussir le contrat', () {
      RoundState done(int annonce) {
        final round = makeRound(
          phase: CoinchePhase.done,
          contract: Contract(
            seat: Seat.south,
            value: 80,
            mode: Suit.coupes,
            multiplier: 1,
          ),
          pointsWon: {Team.ns: 60, Team.ew: 102},
          tricksWon: {Team.ns: 4, Team.ew: 4},
        );
        return round.copyWith(annonces: {Team.ns: annonce, Team.ew: 0});
      }

      expect(scoreRound(done(0))!.made, isFalse);
      expect(scoreRound(done(20))!.made, isTrue);
    });
  });

  group('appels au partenaire (#1457)', () {
    final contract = Contract(
      seat: Seat.west,
      value: 100,
      mode: Suit.coupes,
      multiplier: 1,
    );
    final level = AiLevel.moyen;
    final ace = card(Suit.epees, CoincheRank.ace);
    final sevenEpees = card(Suit.epees, CoincheRank.seven);

    test('appel direct : défausse la carte la plus chère hors atout', () {
      final dix = card(Suit.batons, CoincheRank.ten);
      final hand = [
        dix,
        card(Suit.batons, CoincheRank.dame),
        card(Suit.coupes, CoincheRank.seven),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: contract,
        trick: [
          Play(seat: Seat.north, card: ace),
          Play(seat: Seat.east, card: sevenEpees),
        ],
      );
      final move = chooseCard(round, Seat.south, false, null, level);
      expect(move, dix.id);
    });

    test('pas de défausse de signal si le plus cher vaut moins de 10', () {
      final dame = card(Suit.batons, CoincheRank.dame);
      final seven = card(Suit.coupes, CoincheRank.seven);
      final hand = [dame, seven];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: contract,
        trick: [Play(seat: Seat.north, card: ace)],
      );
      final move = chooseCard(round, Seat.south, false, null, level);
      expect(move, seven.id);
    });
  });

  group('réponse aux appels du partenaire (#1472)', () {
    final contract = Contract(
      seat: Seat.west,
      value: 100,
      mode: Suit.coupes,
      multiplier: 1,
    );
    final level = AiLevel.difficile;
    final roiEpees = card(Suit.epees, CoincheRank.roi);
    final sevenBatons = card(Suit.batons, CoincheRank.seven);
    final eightEpees = card(Suit.epees, CoincheRank.eight);
    final aceEpees = card(Suit.epees, CoincheRank.ace);

    test('bot qui a gagné : rejoue la couleur défaussée par le partenaire', () {
      final dix = card(Suit.batons, CoincheRank.ten);
      final hand = [
        card(Suit.batons, CoincheRank.dame),
        dix,
        card(Suit.epees, CoincheRank.seven),
      ];
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: contract,
        lastWinner: Seat.south,
        lastTrick: [
          Play(seat: Seat.east, card: roiEpees),
          Play(seat: Seat.north, card: sevenBatons),
          Play(seat: Seat.west, card: eightEpees),
          Play(seat: Seat.south, card: aceEpees),
        ],
      );
      final move = chooseCard(round, Seat.south, false, null, level);
      expect(move, dix.id);
    });
  });

  group('annonce du joueur humain (#1473)', () {
    final hand = [
      card(Suit.coupes, CoincheRank.seven),
      card(Suit.coupes, CoincheRank.eight),
      card(Suit.coupes, CoincheRank.nine),
    ];
    final playing = Contract(
      seat: Seat.west,
      value: 80,
      mode: Suit.coupes,
      multiplier: 1,
    );

    test('le joueur peut annoncer à son tour, au premier pli', () {
      final round = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {Seat.south: hand},
        contract: playing,
      );
      expect(canDeclareAnnonce(round, Seat.south), isTrue);
      final after = declareAnnonce(round, Seat.south);
      expect(canDeclareAnnonce(after, Seat.south), isFalse);
      expect(after.annonces[Team.ns], 20);
    });

    test('pas d\'annonce hors de son tour ou sans annonce possible', () {
      final notMyTurn = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.west,
        hands: {Seat.south: hand},
        contract: playing,
      );
      final nothing = makeRound(
        phase: CoinchePhase.playing,
        turn: Seat.south,
        hands: {
          Seat.south: [card(Suit.coupes, CoincheRank.seven)],
        },
        contract: playing,
      );
      expect(canDeclareAnnonce(notMyTurn, Seat.south), isFalse);
      expect(canDeclareAnnonce(nothing, Seat.south), isFalse);
    });
  });
}
