import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';
import 'package:kahwetne/widgets/card_motion.dart';

/// Issue #943 : les paquets posés partent un par un, pas tous en même temps.
/// Issue #1057 : le paquet suivant chevauche le précédent (pas de pause visible).
void main() {
  const flight = Duration(milliseconds: 800);

  test('un seul paquet : ses cartes se suivent à 120 ms', () {
    expect(ramiPackDelays([3]), [
      Duration.zero,
      const Duration(milliseconds: 120),
      const Duration(milliseconds: 240),
    ]);
  });

  test('le paquet suivant part quand le précédent est posé (#1218)', () {
    final delays = ramiPackDelays([3, 2], flight: flight);
    // Dernière carte du 1er paquet à 240 ms ; le 2e part après son vol complet (800 ms).
    expect(delays[3], const Duration(milliseconds: 1040));
    expect(delays[4], const Duration(milliseconds: 1160));
    expect(delays[3] > delays[2], isTrue);
  });

  test(
    'aucun vol de paquet ne commence avant la fin du précédent (#1218, #1221)',
    () {
      // Paquets de 2 cartes : indices 0-1, 2-3, 4-5. Le premier vol de chaque paquet
      // doit partir après l'arrivée de la dernière carte du paquet précédent.
      final delays = ramiPackDelays([2, 2, 2], flight: flight);
      expect(delays[2] >= delays[1] + flight, isTrue);
      expect(delays[4] >= delays[3] + flight, isTrue);
    },
  );

  test('les paquets vides et la liste vide ne produisent aucun délai', () {
    expect(ramiPackDelays(const []), isEmpty);
    expect(ramiPackDelays([0, 0]), isEmpty);
    expect(ramiPackDelays([0, 2]), [
      Duration.zero,
      const Duration(milliseconds: 120),
    ]);
  });

  test('chaque carte garde un délai au plus égal à la suivante', () {
    final delays = ramiPackDelays([4, 1, 3], flight: flight);
    expect(delays.length, 8);
    for (var i = 1; i < delays.length; i++) {
      expect(delays[i] >= delays[i - 1], isTrue);
    }
  });

  test('le jet à la défausse part après la fin du dernier paquet (#1434)', () {
    final packs = [3, 2];
    final delays = ramiPackDelays(packs, flight: flight);
    final end = ramiPacksEndDelay(packs, flight: flight);
    // Dernière carte du dernier paquet (2e) : départ à 1160 ms, arrivée à 1960 ms.
    expect(end, const Duration(milliseconds: 1960));
    expect(end >= delays.last + flight, isTrue);
  });

  test('sans paquet posé, le délai de fin est nul (#1434)', () {
    expect(ramiPacksEndDelay(const []), Duration.zero);
    expect(ramiPacksEndDelay([0, 0]), Duration.zero);
  });

  test('un vol adverse utilise une décélération à l’arrivée (#1057)', () {
    const flight = CardFlight(
      from: Rect.zero,
      to: _noTarget,
      child: SizedBox(),
      curve: Curves.easeOutCubic,
    );
    expect(flight.curve, Curves.easeOutCubic);
  });

  test('un vol par défaut garde la courbe d’origine', () {
    const flight = CardFlight(
      from: Rect.zero,
      to: _noTarget,
      child: SizedBox(),
    );
    expect(flight.curve, Curves.easeInOutCubic);
  });
}

Rect? _noTarget() => null;
