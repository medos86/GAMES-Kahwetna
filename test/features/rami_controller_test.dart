// Tests du contrôleur du Rami : tri de la main, tour de l'IA après son délai, coups refusés, dispose().
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

void main() {
  test('tri par couleur puis par valeur, jokers à la fin', () {
    const hand = [
      rules.RamiCard(id: 'e7', suit: rules.Suit.epees, rank: 7),
      rules.RamiCard(id: 'joker', suit: null, rank: 0),
      rules.RamiCard(id: 'd12', suit: rules.Suit.deniers, rank: 12),
      rules.RamiCard(id: 'd2', suit: rules.Suit.deniers, rank: 2),
    ];
    expect(
      [for (final card in sortRamiHand(hand, RamiSortMode.suit)) card.id],
      ['d2', 'd12', 'e7', 'joker'],
    );
    expect(
      [for (final card in sortRamiHand(hand, RamiSortMode.rank)) card.id],
      ['d2', 'e7', 'd12', 'joker'],
    );
  });

  test("le tour de l'IA arrive ramiAiDelay après la défausse du joueur", () {
    fakeAsync((async) {
      // Tirage constant 0.0 : l'IA prend la défausse au premier tour.
      final c = RamiController(
        targetScore: 100,
        difficulty: rules.AiLevel.facile,
        random: () => 0.0,
      );
      expect(c.canDraw, isTrue);
      c.drawFromStock();
      expect(c.game.phase, rules.RamiPhase.play);

      c.discardOne(c.hand.first.id);
      expect(c.game.turn, 1);

      async.elapse(ramiAiDelay - const Duration(milliseconds: 1));
      expect(c.game.phase, rules.RamiPhase.draw);

      async.elapse(const Duration(milliseconds: 1));
      expect(c.game.phase, rules.RamiPhase.play);
      c.dispose();
    });
  });

  test(
    "l'IA attend la fin des animations de ses paquets avant son coup (#1586)",
    () {
      fakeAsync((async) {
        final c = RamiController(
          targetScore: 100,
          difficulty: rules.AiLevel.facile,
          random: () => 0.0,
        );
        c.drawFromStock();
        c.discardOne(c.hand.first.id);
        expect(c.game.turn, 1);

        // Vols en cours : l'IA reste à son tour bien après ramiAiDelay.
        c.beginAnimation();
        async.elapse(const Duration(seconds: 5));
        expect(c.game.phase, rules.RamiPhase.draw);

        // Vols finis : l'IA joue ramiAiDelay plus tard.
        c.endAnimation();
        async.elapse(ramiAiDelay - const Duration(milliseconds: 1));
        expect(c.game.phase, rules.RamiPhase.draw);
        async.elapse(const Duration(milliseconds: 1));
        expect(c.game.phase, rules.RamiPhase.play);
        c.dispose();
      });
    },
  );

  test(
    "la distribution et un vol en cours bloquent l'IA jusqu'à la fin des deux (#1665)",
    () {
      fakeAsync((async) {
        final c = RamiController(
          targetScore: 100,
          difficulty: rules.AiLevel.facile,
          random: () => 0.0,
        );
        c.drawFromStock();
        c.discardOne(c.hand.first.id);
        expect(c.game.turn, 1);

        // Distribution puis vol qui se chevauchent : l'IA attend les deux.
        c.beginAnimation();
        c.beginAnimation();
        async.elapse(const Duration(seconds: 5));
        expect(c.game.phase, rules.RamiPhase.draw);

        // Un seul vol fini : l'IA attend encore l'autre.
        c.endAnimation();
        async.elapse(const Duration(seconds: 5));
        expect(c.game.phase, rules.RamiPhase.draw);

        // Les deux finis : l'IA joue ramiAiDelay plus tard.
        c.endAnimation();
        async.elapse(ramiAiDelay);
        expect(c.game.phase, rules.RamiPhase.play);
        c.dispose();
      });
    },
  );

  test("dispose annule le minuteur de l'IA", () {
    fakeAsync((async) {
      final c = RamiController(
        targetScore: 100,
        difficulty: rules.AiLevel.moyen,
        random: () => 0.0,
      );
      c.drawFromStock();
      c.discardOne(c.hand.first.id);
      expect(async.pendingTimers, isNotEmpty);
      c.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('un coup refusé prévient sans changer la partie', () {
    final messages = <String>[];
    final c = RamiController(
      targetScore: 100,
      difficulty: rules.AiLevel.facile,
      random: () => 0.0,
      onMessage: messages.add,
    );
    final before = c.game;
    c.pose(); // aucune carte sélectionnée : la pose est refusée
    expect(identical(c.game, before), isTrue);
    expect(messages.length, 1);
    c.dispose();
  });

  test('première tournée : la pose refusée explique pourquoi', () {
    final messages = <String>[];
    final c = RamiController(
      targetScore: 100,
      difficulty: rules.AiLevel.facile,
      random: () => 0.0,
      onMessage: messages.add,
    );
    expect(c.game.firstTour, isTrue);
    c.pose();
    expect(messages.single, Strings.ramiFirstTourNoLay);
    c.dispose();
  });

  test('première tournée : poser sur la table est refusé', () {
    final messages = <String>[];
    final c = RamiController(
      targetScore: 100,
      difficulty: rules.AiLevel.facile,
      random: () => 0.0,
      onMessage: messages.add,
    );
    c.layOffCard('x', 'y');
    expect(messages.single, Strings.ramiFirstTourNoLay);
    c.dispose();
  });

  test('la carte piochée arrive à la fin de la main', () {
    final c = RamiController(
      targetScore: 100,
      difficulty: rules.AiLevel.facile,
      random: () => 0.0,
    );
    final before = [for (final card in c.displayed) card.id];
    c.drawFromStock();
    final after = [for (final card in c.displayed) card.id];
    expect(after.length, before.length + 1);
    expect(after.sublist(0, before.length), before);
    c.dispose();
  });
}
