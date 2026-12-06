// Sons du Rami (#1437) : chaque action émet son effet, y compris celles des adversaires.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/audio/sounds.dart';
import 'package:kahwetne/features/rami/rami_sounds.dart';
import 'package:kahwetne/game/rami.dart' as rules;

void main() {
  final base = rules.newMatch(100, () => 0.5);
  const card = rules.RamiCard(
    id: 'x',
    suit: rules.RamiSuit.epees,
    rank: 3,
  );

  test('pioche joueur ou adversaire : son de pioche', () {
    final hands = [for (final h in base.hands) [...h]];
    hands[1] = [...hands[1], card];
    final after = base.copyWith(hands: hands);
    expect(ramiTransitionSounds(base, after), [Sfx.draw]);
  });

  test('pose ou défausse : son de pose', () {
    final hands = [for (final h in base.hands) [...h]];
    hands[2] = hands[2].sublist(1);
    final after = base.copyWith(hands: hands);
    expect(ramiTransitionSounds(base, after), [Sfx.place]);
  });

  test('aucun changement : aucun son', () {
    expect(ramiTransitionSounds(base, base), isEmpty);
  });

  test('nouvelle manche : pas de son ici (distribution gérée à part)', () {
    final after = rules.nextRound(base, () => 0.5);
    expect(ramiTransitionSounds(base, after), isEmpty);
  });
}
