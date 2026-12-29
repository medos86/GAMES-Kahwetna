import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/audio/sounds.dart';
import 'package:kahwetne/core/feedback/capture_feedback.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/core/services/feedback_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Réglages Sons et Vibrations (#2244).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    soundEnabled.value = true;
    vibrationEnabled.value = true;
  });

  tearDown(() {
    soundEnabled.value = true;
    vibrationEnabled.value = true;
  });

  test('activés par défaut', () async {
    await loadFeedbackSettings();
    expect(soundEnabled.value, isTrue);
    expect(vibrationEnabled.value, isTrue);
  });

  test('le choix est sauvegardé puis relu', () async {
    await setSoundEnabled(false);
    await setVibrationEnabled(false);
    soundEnabled.value = true;
    vibrationEnabled.value = true;
    await loadFeedbackSettings();
    expect(soundEnabled.value, isFalse);
    expect(vibrationEnabled.value, isFalse);
  });

  test('son coupé : rien n\'est chargé ni joué', () async {
    var loads = 0;
    final original = Sounds.loader;
    addTearDown(() => Sounds.loader = original);
    Sounds.loader = () async => loads++;

    soundEnabled.value = false;
    await Sounds.play(Sfx.win);
    expect(loads, 0);

    soundEnabled.value = true;
    await Sounds.play(Sfx.win);
    expect(loads, 1);
  });

  test('la vibration de sélection respecte le réglage', () async {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    vibrationEnabled.value = false;
    await selectionHaptic();
    expect(calls, isEmpty);

    vibrationEnabled.value = true;
    await selectionHaptic();
    expect(calls.single.method, 'HapticFeedback.vibrate');
  });

  test('capture Chkobba sans vibration : le son reste', () async {
    final calls = <String>[];
    GameHaptics.impact = (_) async => calls.add('vibrate');
    addTearDown(() => GameHaptics.impact = GameHaptics.systemImpact);
    CaptureFeedback.playSound = (_) async => calls.add('sound');

    vibrationEnabled.value = false;
    await CaptureFeedback.onCapture(special: false);
    await CaptureFeedback.onCapture(special: true);
    expect(calls, ['sound']);
  });
}
