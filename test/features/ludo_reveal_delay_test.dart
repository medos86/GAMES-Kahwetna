// Écran de choix après la dernière arrivée humaine : pions dorés, 3 s, puis ouverture unique (#1332).
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_controller.dart';
import 'package:kahwetne/game/ludo.dart';

List<Token> _tokens(LudoColor color, List<int> progress) {
  return [
    for (var i = 0; i < progress.length; i++)
      Token(id: '${color.name}-$i', color: color, progress: progress[i]),
  ];
}

LudoController _lastArrival() {
  final state = newLudoGame().copyWith(
    turn: LudoColor.blue,
    phase: LudoPhase.move,
    dice: 1,
    rankings: [],
    tokens: [
      ..._tokens(LudoColor.blue, [56, 57, 57, 57]),
      ..._tokens(LudoColor.red, [10, 10, 10, 10]),
    ],
  );
  final c = LudoController(
    playerCount: 1,
    difficulty: LudoAiLevel.facile,
    random: () => 0.0,
  );
  c.applySnapshot(state.toJson());
  return c;
}

void main() {
  test('le choix s ouvre une seule fois, sans clignoter pendant que l IA joue (#1332)', () {
    fakeAsync((async) {
      final c = _lastArrival();
      c.tapToken('blue-0');
      expect(c.humansDone, isTrue);
      expect(c.goldenFinish, isTrue);
      expect(c.choiceOpen, isFalse);

      var opened = false;
      var closedAfterOpen = false;
      for (var t = 0; t < 8000; t += 100) {
        async.elapse(const Duration(milliseconds: 100));
        if (c.choiceOpen) {
          opened = true;
        } else if (opened) {
          closedAfterOpen = true;
        }
      }
      expect(opened, isTrue);
      expect(closedAfterOpen, isFalse);
      expect(c.goldenFinish, isFalse);
      c.dispose();
    });
  });

  test('l écran n apparaît qu après 3 s de pions dorés (#1332)', () {
    fakeAsync((async) {
      final c = _lastArrival();
      c.tapToken('blue-0');
      // Juste avant la fin du délai : pas encore ouvert.
      async.elapse(const Duration(seconds: 2));
      expect(c.choiceOpen, isFalse);
      async.elapse(const Duration(seconds: 3));
      expect(c.choiceOpen, isTrue);
      c.dispose();
    });
  });
}
