// Effets lumineux du cadre Ludo : courts, non bloquants et désactivables.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/feedback_settings.dart';
import 'package:kahwetne/features/ludo/fx/ludo_frame_effects.dart';
import 'package:kahwetne/game/ludo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _colors = {
  LudoColor.red: Color(0xFFFF0000),
  LudoColor.green: Color(0xFF00FF00),
  LudoColor.yellow: Color(0xFFFFFF00),
  LudoColor.blue: Color(0xFF0000FF),
};

final _start = newLudoGame();
final _six = _start.copyWith(
  rollId: _start.rollId + 1,
  dice: 6,
  diceOwner: LudoColor.red,
);

Future<void> _pump(WidgetTester tester, LudoState game, {bool still = false}) =>
    tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: LudoFrameEffects(game: game, colors: _colors),
        ),
      ),
    );

final _lights = find.byKey(const ValueKey('ludo-lights'));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    boardLights.value = true;
  });

  test('chaque événement a son effet, la victoire en priorité', () {
    expect(ludoLightEffect(_start, _start), isNull);
    expect(
      ludoLightEffect(_start, _six),
      (LudoLightEffect.six, LudoColor.red),
    );
    final arrived = _six.copyWith(
      tokens: [
        for (final k in _six.tokens)
          k.id == 'red-0' ? k.copyWith(progress: ludoFinish) : k,
      ],
    );
    expect(
      ludoLightEffect(_start, arrived),
      (LudoLightEffect.arrival, LudoColor.red),
    );
    final captured = _six.copyWith(
      note: const CapturedNote(LudoColor.green, [LudoColor.red]),
    );
    expect(
      ludoLightEffect(_start, captured),
      (LudoLightEffect.capture, LudoColor.green),
    );
    final won = arrived.copyWith(rankings: [LudoColor.red]);
    expect(
      ludoLightEffect(_start, won),
      (LudoLightEffect.victory, LudoColor.red),
    );
  });

  testWidgets('un 6 allume le cadre puis tout s éteint', (tester) async {
    await _pump(tester, _start);
    expect(_lights, findsNothing);
    await _pump(tester, _six);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_lights, findsOneWidget);
    await tester.pumpAndSettle();
    expect(_lights, findsNothing);
  });

  testWidgets('rien si les animations sont réduites', (tester) async {
    await _pump(tester, _start, still: true);
    await _pump(tester, _six, still: true);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_lights, findsNothing);
  });

  testWidgets('rien si le réglage Lumières est coupé', (tester) async {
    await setBoardLights(false);
    await _pump(tester, _start);
    await _pump(tester, _six);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_lights, findsNothing);
  });

  test('le réglage Lumières est sauvegardé et relu', () async {
    await setBoardLights(false);
    boardLights.value = true;
    await loadFeedbackSettings();
    expect(boardLights.value, isFalse);
  });
}
