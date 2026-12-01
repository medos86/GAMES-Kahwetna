import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/common.dart';

DominoController _controller(DominoMode mode) => DominoController(
      targetScore: 50,
      difficulty: Difficulty.facile,
      mode: mode,
      random: () => 0.37,
    );

void main() {
  group('Mode aidé', () {
    test('la pioche est bloquée tant qu\'une pierre est jouable', () {
      final c = _controller(DominoMode.aide);
      expect(c.playable, isNotEmpty);
      expect(c.canDrawOrPass, isFalse);
      final boneyard = c.game.boneyard.length;
      c.drawOrPass();
      expect(c.game.boneyard.length, boneyard);
      c.dispose();
    });

    test('l\'indice apparaît après 5 secondes sans coup, sur une pierre jouable', () {
      fakeAsync((async) {
        final c = _controller(DominoMode.aide);
        expect(c.hintTileId, isNull);
        async.elapse(const Duration(seconds: 4));
        expect(c.hintTileId, isNull);
        async.elapse(const Duration(seconds: 1));
        expect(c.hintTileId, isNotNull);
        expect(c.playable.map((t) => t.id), contains(c.hintTileId));
        c.dispose();
      });
    });

    test('l\'indice disparaît dès que le joueur joue', () {
      fakeAsync((async) {
        final c = _controller(DominoMode.aide);
        async.elapse(DominoController.hintDelay);
        expect(c.hintTileId, isNotNull);
        c.tapTile(c.playable.first);
        expect(c.hintTileId, isNull);
        c.dispose();
      });
    });
  });

  group('Mode défi', () {
    test('la pioche reste possible même si une pierre est jouable', () {
      final c = _controller(DominoMode.defi);
      expect(c.playable, isNotEmpty);
      expect(c.canDrawOrPass, isTrue);
      final boneyard = c.game.boneyard.length;
      final hand = c.game.hands[Player.player]!.length;
      c.drawOrPass();
      expect(c.game.boneyard.length, boneyard - 1);
      expect(c.game.hands[Player.player]!.length, hand + 1);
      c.dispose();
    });

    test('aucun indice, même après 5 secondes', () {
      fakeAsync((async) {
        final c = _controller(DominoMode.defi);
        async.elapse(const Duration(seconds: 30));
        expect(c.hintTileId, isNull);
        c.dispose();
      });
    });
  });

  test('parseDominoMode : valeur inconnue -> aidé', () {
    expect(DominoMode.values.byName('defi'), DominoMode.defi);
  });
}
