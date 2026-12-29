import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/audio/sounds.dart';
import 'package:kahwetne/core/feedback/capture_feedback.dart';
import 'package:kahwetne/core/feedback/haptics.dart';

// Retour de capture (#913) : une vibration simple, double vibration + son pour Chkobba / 7AYA.
void main() {
  late List<String> calls;

  setUp(() {
    calls = [];
    GameHaptics.impact = (impulse) async => calls.add(impulse.name);
    GameHaptics.wait = (_) async {};
    CaptureFeedback.playSound = (sfx) async {
      calls.add('sound:${sfx.name}');
    };
  });

  tearDown(() {
    GameHaptics.impact = GameHaptics.systemImpact;
    GameHaptics.wait = Future<void>.delayed;
    CaptureFeedback.playSound = Sounds.play;
  });

  test('capture simple : une seule petite vibration, pas de son', () async {
    await CaptureFeedback.onCapture(special: false);

    expect(calls, ['light']);
  });

  test('Chkobba ou 7AYA : petit son puis double vibration', () async {
    await CaptureFeedback.onCapture(special: true);

    expect(calls, ['sound:${Sfx.capture.name}', 'medium', 'heavy']);
  });

  test("haptique indisponible : pas d'erreur propagée", () async {
    GameHaptics.impact = (_) async => throw StateError('no binding');

    await CaptureFeedback.onCapture(special: true);
    await CaptureFeedback.onCapture(special: false);
  });
}
