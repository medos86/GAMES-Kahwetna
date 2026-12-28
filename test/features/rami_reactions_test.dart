// #763 : mapping des réactions du Rami.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/reactions/reaction_mood.dart';
import 'package:kahwetne/features/rami/rami_reactions.dart';
import 'package:kahwetne/game/rami.dart';

void main() {
  final start = newMatch(100, () => 0.5);

  test('un nouveau paquet fait rire son auteur', () {
    final now = start.copyWith(
      table: const [Meld(id: 'm1', cards: [], owner: 2)],
    );
    expect(ramiReactions(start, now), {2: ReactionMood.laugh});
    expect(ramiReactions(now, now), isEmpty);
  });

  test('une défausse ramassée dégoûte celui qui l’a jetée', () {
    final before = start.copyWith(turn: 1);
    final now = before.copyWith(takenId: 'x');
    expect(ramiReactions(before, now), {0: ReactionMood.disgust});
  });
}
