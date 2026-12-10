import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_perspective.dart';
import 'package:kahwetne/game/common.dart';

List<String> _ids(List<ChkobbaCard> cards) => [for (final c in cards) c.id];

void main() {
  group('Vue par place (#1570)', () {
    test('appliquée deux fois : retrouve l\'état d\'origine', () {
      final s = chkobbaDemoChoiceState();
      expect(flipState(flipState(s)).toJson(), s.toJson());
    });

    test('les mains et le tour sont échangés', () {
      final s = chkobbaDemoChoiceState();
      final f = flipState(s);
      expect(_ids(f.hands[Player.opponent]!), _ids(s.hands[Player.player]!));
      expect(f.turn, flipPlayer(s.turn));
    });

    test('le tapis et le talon ne bougent pas', () {
      final s = chkobbaDemoChoiceState();
      final f = flipState(s);
      expect(_ids(f.table), _ids(s.table));
      expect(f.deck.length, s.deck.length);
    });

    test('un résultat de coup est vu depuis l\'autre place', () {
      final s = chkobbaDemoChoiceState();
      final r = playCard(
        s,
        Player.player,
        'epees-7',
        chosenIds: ['epees-3', 'batons-4'],
      );
      final f = flipResult(r);
      expect(f.state.turn, flipPlayer(r.state.turn));
      expect(_ids(f.captured), _ids(r.captured));
      expect(f.chkobba, r.chkobba);
    });
  });
}
