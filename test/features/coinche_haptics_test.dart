import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/game/coinche.dart';

// Vibrations de la Coinche (#2320).
void main() {
  test("l'annonce du joueur vibre", () {
    final played = <Impulse>[];
    GameHaptics.impact = (impulse) async => played.add(impulse);
    addTearDown(() => GameHaptics.impact = GameHaptics.systemImpact);
    final c = CoincheController(
      target: 1000,
      difficulty: Difficulty.moyen,
      random: () => 0.5,
    );
    final start = c.round;
    expect(coincheHaptic(start, start), isNull);

    c.callBid(const PassBid());
    expect(coincheHaptic(start, c.round), Haptic.select);
    expect(played, [Impulse.selection]);
    c.dispose();
  });
}
