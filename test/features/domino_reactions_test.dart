// #763 : mapping des réactions du Domino.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/reactions/reaction_mood.dart';
import 'package:kahwetne/features/domino/domino_reactions.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

void main() {
  final start = newDominoRound(targetScore: 100, random: () => 0.5);
  PlacedTile tile(int a, int b) =>
      PlacedTile(id: '$a-$b', a: a, b: b, left: a, right: b);

  test('une passe fait réfléchir le joueur bloqué', () {
    final now = start.copyWith(consecutivePasses: 1, turn: Player.opponent);
    expect(dominoReactions(start, now), {0: ReactionMood.thinking});
  });

  test('un double posé fait rire son auteur, pas une pierre simple', () {
    expect(
      dominoReactions(start, start.copyWith(chain: [tile(6, 6)])),
      {0: ReactionMood.laugh},
    );
    expect(
        dominoReactions(start, start.copyWith(chain: [tile(6, 5)])), isEmpty);
    expect(dominoReactions(start, start), isEmpty);
  });
}
