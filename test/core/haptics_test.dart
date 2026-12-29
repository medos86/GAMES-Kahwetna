import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/core/services/feedback_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Service de vibrations (#2316).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Object> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    vibrationEnabled.value = true;
    GameHaptics.impact = (impulse) async => calls.add(impulse);
    GameHaptics.wait = (gap) async => calls.add(gap);
  });

  tearDown(() {
    vibrationEnabled.value = true;
    GameHaptics.impact = GameHaptics.systemImpact;
    GameHaptics.wait = Future<void>.delayed;
  });

  test('chaque événement a un motif', () {
    expect(hapticPatterns.keys, containsAll(Haptic.values));
  });

  test('les impulsions sont séparées par un écart', () async {
    await GameHaptics.play(Haptic.special);
    expect(calls, [Impulse.medium, hapticGap, Impulse.heavy]);
  });

  test('fin de partie : victoire ou défaite', () async {
    await GameHaptics.end(won: false);
    expect(calls, [Impulse.heavy]);
    calls.clear();
    await GameHaptics.end(won: true);
    expect(calls.whereType<Impulse>(), hapticPatterns[Haptic.win]);
  });

  test('vibrations coupées : rien', () async {
    vibrationEnabled.value = false;
    await GameHaptics.play(Haptic.win);
    expect(calls, isEmpty);
  });

  test(
    "activer le réglage donne un aperçu, le couper n'en donne pas",
    () async {
      await setVibrationEnabled(false);
      expect(calls, isEmpty);
      await setVibrationEnabled(true);
      expect(calls, [Impulse.selection]);
    },
  );

  test('chaque impulsion appelle le système', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var count = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      count++;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    for (final impulse in Impulse.values) {
      await GameHaptics.systemImpact(impulse);
    }
    expect(count, Impulse.values.length);
  });
}
