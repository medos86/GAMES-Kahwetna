import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

// Vibrations du Rami (#2321).
void main() {
  test('pioche puis défausse du joueur vibrent', () {
    final played = <Impulse>[];
    GameHaptics.impact = (impulse) async => played.add(impulse);
    addTearDown(() => GameHaptics.impact = GameHaptics.systemImpact);
    final c = RamiController(
      targetScore: 100,
      difficulty: rules.AiLevel.facile,
      random: () => 0.0,
    );
    final start = c.game;
    expect(ramiHaptic(start, start), isNull);

    c.drawFromStock();
    expect(played, [Impulse.selection]);
    c.discardOne(c.hand.first.id);
    expect(played, [Impulse.selection, Impulse.light]);
    c.dispose();
  });
}
