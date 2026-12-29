import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/features/ludo/ludo_controller.dart';
import 'package:kahwetne/game/ludo.dart';

// Vibrations du Ludo (#2317).
void main() {
  const humans = [LudoColor.blue];
  final start = newLudoGame(LudoColor.blue, [LudoColor.blue, LudoColor.red]);

  test('premier arrivé : victoire ou défaite', () {
    expect(
      ludoMoveHaptic(
        start,
        start.copyWith(rankings: [LudoColor.blue]),
        humans,
      ),
      Haptic.win,
    );
    expect(
      ludoMoveHaptic(start, start.copyWith(rankings: [LudoColor.red]), humans),
      Haptic.lose,
    );
  });

  test('état inchangé : aucune vibration', () {
    expect(ludoMoveHaptic(start, start, humans), isNull);
  });

  test('capture : captureur, victime ou spectateur', () {
    expect(
      ludoCaptureHaptic(
        const CapturedNote(LudoColor.blue, [LudoColor.red]),
        humans,
      ),
      Haptic.special,
    );
    expect(
      ludoCaptureHaptic(
        const CapturedNote(LudoColor.red, [LudoColor.blue]),
        humans,
      ),
      Haptic.lose,
    );
    expect(
      ludoCaptureHaptic(
        const CapturedNote(LudoColor.red, [LudoColor.green]),
        humans,
      ),
      isNull,
    );
  });

  test('le lancer du joueur vibre', () {
    final played = <Impulse>[];
    GameHaptics.impact = (impulse) async => played.add(impulse);
    GameHaptics.wait = (_) async {};
    addTearDown(() {
      GameHaptics.impact = GameHaptics.systemImpact;
      GameHaptics.wait = Future<void>.delayed;
    });
    final c = LudoController(
      playerCount: 1,
      difficulty: AiLevel.facile,
      random: () => 0.0,
    );
    c.roll();
    expect(played, isNotEmpty);
    c.dispose();
  });
}
