import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/app/game_routes.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/common.dart';

LaunchRequest _request(String name, {String mode = 'automatique'}) =>
    LaunchRequest(
      game: gameEntries.firstWhere((g) => g.name == name),
      difficulty: Difficulty.facile,
      target: 11,
      players: 1,
      mode: mode,
    );

void main() {
  group('mode de la Chkobba', () {
    test('absent ou inconnu : automatique', () {
      expect(parseChkobbaMode(null), ChkobbaMode.automatique);
      expect(parseChkobbaMode('nimporte'), ChkobbaMode.automatique);
    });

    test('manuel reconnu', () {
      expect(parseChkobbaMode('manuel'), ChkobbaMode.manuel);
    });

    test('l\'URL de la Chkobba porte le mode choisi', () {
      expect(
        _request('Chkobba', mode: 'manuel').location,
        endsWith('&mode=manuel'),
      );
    });

    test('les autres jeux gardent leur URL sans mode', () {
      expect(_request('Domino').location, isNot(contains('mode=')));
    });
  });
}
