import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';

ChkobbaCard _c(int rank, ChkobbaSuit suit) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

void main() {
  test('nom des cartes en français', () {
    expect(chkobbaCardLabel(_c(7, ChkobbaSuit.batons)), '7 de bâtons');
    expect(chkobbaCardLabel(_c(1, ChkobbaSuit.epees)), '1 de épées');
    expect(chkobbaCardLabel(_c(3, ChkobbaSuit.deniers)), '3 de deniers');
    expect(chkobbaCardLabel(_c(9, ChkobbaSuit.coupes)), '9 de coupes');
  });

  test('pose : le joueur et l\'adversaire', () {
    final card = _c(2, ChkobbaSuit.batons);
    expect(
      describeMove(card, const [], byPlayer: true),
      'Tu poses le 2 de bâtons',
    );
    expect(
      describeMove(card, const [], byPlayer: false),
      'L\'adversaire pose le 2 de bâtons',
    );
  });

  test('prise : la somme des cartes prises', () {
    final card = _c(7, ChkobbaSuit.batons);
    final taken = [_c(3, ChkobbaSuit.deniers), _c(4, ChkobbaSuit.coupes)];
    expect(
      describeMove(card, taken, byPlayer: true),
      'Tu prends avec le 7 de bâtons : 3 + 4',
    );
    expect(
      describeMove(card, taken, byPlayer: false),
      'L\'adversaire prend avec le 7 de bâtons : 3 + 4',
    );
  });
}
