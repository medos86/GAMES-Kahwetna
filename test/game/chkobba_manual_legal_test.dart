import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';

ChkobbaCard _c(ChkobbaSuit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

void main() {
  // #1176, #1178 : règles SCOBA sur la sélection manuelle.
  test('somme exacte = prise légale', () {
    final table = [_c(ChkobbaSuit.deniers, 3), _c(ChkobbaSuit.coupes, 2)];
    const ids = ['deniers-3', 'coupes-2'];
    expect(isLegalManualCapture(table, 5, ids), isTrue);
  });

  test('une carte de même valeur sur le tapis prime : 3 + 2 refusés', () {
    final table = [
      _c(ChkobbaSuit.deniers, 3),
      _c(ChkobbaSuit.coupes, 2),
      _c(ChkobbaSuit.epees, 5),
    ];
    const ids = ['deniers-3', 'coupes-2'];
    expect(isLegalManualCapture(table, 5, ids), isFalse);
    expect(isLegalManualCapture(table, 5, ['epees-5']), isTrue);
  });

  test('sélection vide ou somme fausse : pas de prise', () {
    final table = [_c(ChkobbaSuit.deniers, 3)];
    expect(isLegalManualCapture(table, 5, const []), isFalse);
    expect(isLegalManualCapture(table, 5, ['deniers-3']), isFalse);
  });

  test('bestCaptureIds renvoie la meilleure prise adverse', () {
    final table = [_c(ChkobbaSuit.deniers, 3), _c(ChkobbaSuit.coupes, 4)];
    expect(bestCaptureIds(table, 7), {'deniers-3', 'coupes-4'});
    expect(bestCaptureIds(table, 9), isEmpty);
  });
}
