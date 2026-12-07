import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';
import 'package:kahwetne/features/chkobba/chkobba_table.dart';
import 'package:kahwetne/game/chkobba.dart';

void main() {
  test('seuls les carreaux sont sans bordure', () {
    for (final suit in ChkobbaSuit.values) {
      final card = ChkobbaCard(suit: suit, rank: 3, id: '');
      expect(
        chkobbaCardIsBorderless(card),
        suit == ChkobbaSuit.deniers,
        reason: suit.name,
      );
    }
  });

  test('le tapis ajoute une ombre 3D sans contour', () {
    final deco = chkobbaTapisCardDecoration();
    expect(deco.border, isNull);
    expect(deco.boxShadow, isNotNull);
    expect(deco.boxShadow!.length, greaterThanOrEqualTo(2));
    expect(deco.boxShadow!.every((s) => s.offset.dy > 0), isTrue);
  });
}
