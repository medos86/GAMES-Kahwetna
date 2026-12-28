// #763 : mapping des réactions du Ludo.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/reactions/reaction_mood.dart';
import 'package:kahwetne/features/ludo/ludo_reactions.dart';
import 'package:kahwetne/game/ludo.dart';

void main() {
  test('capture : le capteur rit, la victime est fâchée, une seule fois', () {
    final start = newLudoGame();
    final colors = LudoColor.values;
    final now = start.copyWith(note: CapturedNote(colors[0], [colors[1]]));
    expect(ludoReactions(start, now), {
      0: ReactionMood.laugh,
      1: ReactionMood.angry,
    });
    expect(ludoReactions(now, now), isEmpty);
    expect(ludoReactions(start, start), isEmpty);
  });
}
