import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_mascot.dart';
import 'package:kahwetne/game/common.dart';

void main() {
  group('opponentMascotMood', () {
    test('sans événement spécial : neutre', () {
      expect(opponentMascotMood(), MascotMood.neutral);
    });

    test('Chkobba ou 7AYA de l\'adversaire : très content', () {
      expect(opponentMascotMood(chkobba: Player.opponent), MascotMood.happy);
      expect(opponentMascotMood(haya: Player.opponent), MascotMood.happy);
    });

    test('Chkobba ou 7AYA du joueur : adversaire fâché', () {
      expect(opponentMascotMood(chkobba: Player.player), MascotMood.angry);
      expect(opponentMascotMood(haya: Player.player), MascotMood.angry);
    });

    test('transparent seulement si fâché ou très content', () {
      expect(mascotIsTransparent(MascotMood.happy), isTrue);
      expect(mascotIsTransparent(MascotMood.angry), isTrue);
      expect(mascotIsTransparent(MascotMood.neutral), isFalse);
    });
  });

  group('MascotSchedule', () {
    test('une manche donne au plus 5 apparitions', () {
      final schedule = MascotSchedule();
      var shown = 0;
      for (var i = 0; i < 30; i++) {
        if (schedule.onCapture()) shown++;
      }
      expect(shown, mascotMaxPerRound);
      expect(schedule.shown, mascotMaxPerRound);
    });

    test('au moins 4 apparitions si la manche a assez de prises', () {
      final schedule = MascotSchedule();
      var shown = 0;
      for (var i = 0; i < 12; i++) {
        if (schedule.onCapture()) shown++;
      }
      expect(shown, greaterThanOrEqualTo(4));
    });

    test('espacement : pas deux apparitions de suite', () {
      final schedule = MascotSchedule();
      final results = [for (var i = 0; i < 6; i++) schedule.onCapture()];
      expect(results, [true, false, true, false, true, false]);
    });

    test('reset : nouvelle manche, compteur remis à zéro', () {
      final schedule = MascotSchedule();
      for (var i = 0; i < 30; i++) {
        schedule.onCapture();
      }
      schedule.reset();
      expect(schedule.shown, 0);
      expect(schedule.onCapture(), isTrue);
    });
  });
}
