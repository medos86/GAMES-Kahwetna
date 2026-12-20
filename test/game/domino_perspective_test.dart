import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:kahwetne/game/domino_perspective.dart';

DominoState _fresh() => newDominoRound(targetScore: 50, random: () => 0.5);

void main() {
  test('la main adverse est masquée, la sienne reste visible', () {
    final s = _fresh();
    final view = maskDominoStateFor(s, Player.player);
    expect(view.hands[Player.player], s.hands[Player.player]);
    expect(
      view.hands[Player.opponent]!.every((t) => t == dominoHiddenTile),
      isTrue,
    );
    expect(
      view.hands[Player.opponent]!.length,
      s.hands[Player.opponent]!.length,
    );
  });

  test('la pioche est masquée mais garde son nombre de dos', () {
    final s = _fresh();
    final view = maskDominoStateFor(s, Player.opponent);
    expect(view.boneyard.length, s.boneyard.length);
    expect(view.boneyard.every((t) => t == dominoHiddenTile), isTrue);
  });

  test('en fin de manche, les mains sont révélées', () {
    final s = _fresh().copyWith(roundWinner: Player.player);
    final view = maskDominoStateFor(s, Player.player);
    expect(view.hands[Player.opponent], s.hands[Player.opponent]);
  });

  test('deux échanges de place rendent l\'état d\'origine', () {
    final s = _fresh();
    expect(flipDominoState(flipDominoState(s)).turn, s.turn);
    expect(
      flipDominoState(flipDominoState(s)).hands[Player.player],
      s.hands[Player.player],
    );
  });

  test('l\'échange de place inverse le tour et les mains', () {
    final s = _fresh();
    final flipped = flipDominoState(s);
    expect(flipped.turn, other(s.turn));
    expect(flipped.hands[Player.opponent], s.hands[Player.player]);
  });
}
