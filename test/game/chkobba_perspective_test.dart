import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_perspective.dart';
import 'package:kahwetne/game/common.dart';

void main() {
  group('Vue par place (#1570)', () {
    test('appliquée deux fois : retrouve l\'état d\'origine', () {
      final s = chkobbaDemoChoiceState();
      expect(flipState(flipState(s)).toJson(), s.toJson());
    });

    test('les mains et le tour sont échangés', () {
      final s = chkobbaDemoChoiceState();
      final f = flipState(s);
      expect(f.hands[Player.opponent]!.map((c) => c.id).toList(),
          s.hands[Player.player]!.map((c) => c.id).toList());
      expect(f.turn, flipPlayer(s.turn));
    });

    test('le tapis et le talon ne bougent pas', () {
      final s = chkobbaDemoChoiceState();
      final f = flipState(s);
      expect(f.table.map((c) => c.id).toList(),
          s.table.map((c) => c.id).toList());
      expect(f.deck.length, s.deck.length);
    });

    test('un résultat de coup est vu depuis l\'autre place', () {
      final s = chkobbaDemoChoiceState();
      final r = playCard(s, Player.player, 'epees-7',
          chosenIds: ['epees-3', 'batons-4']);
      final f = flipResult(r);
      expect(f.state.turn, flipPlayer(r.state.turn));
      expect(f.captured.map((c) => c.id).toList(),
          r.captured.map((c) => c.id).toList());
      expect(f.chkobba, r.chkobba);
    });
  });
}
