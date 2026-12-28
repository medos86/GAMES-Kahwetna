// #763 : réactions BD partagées (affichage, durée, reprise, réglage).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/reactions/reaction_mood.dart';
import 'package:kahwetne/core/services/persistent_game_controller.dart';
import 'package:kahwetne/core/services/reaction_stickers.dart';
import 'package:kahwetne/widgets/game_reactions.dart';
import 'package:kahwetne/widgets/reaction_sticker.dart';
import 'package:material_ui/material_ui.dart';

class _Controller extends PersistentGameController {
  _Controller() : super(gameKey: 'test');

  int value = 0;

  void bump() {
    value++;
    notifyListeners();
  }

  @override
  Map<String, dynamic>? snapshot() => null;
  @override
  void applySnapshot(Map<String, dynamic> json) {}
  @override
  void startFresh() {}
  @override
  void newGame() {}
}

void main() {
  tearDown(() => reactionStickers.value = true);

  testWidgets('le sticker apparaît sur son siège puis disparaît', (
    tester,
  ) async {
    final reactions = GameReactions();
    await tester.pumpWidget(
      MaterialApp(
        home: ReactionScope(
          reactions: reactions,
          child: const ReactionAnchor(seat: 1, child: SizedBox.square()),
        ),
      ),
    );
    reactions.show(1, ReactionMood.laugh);
    await tester.pump();
    expect(find.byType(ReactionSticker), findsOneWidget);
    await tester.pump(reactionShowDuration);
    expect(find.byType(ReactionSticker), findsNothing);
    reactions.dispose();
  });

  testWidgets('une seule réaction à la fois, les autres attendent', (
    tester,
  ) async {
    final reactions = GameReactions()
      ..show(0, ReactionMood.laugh)
      ..show(1, ReactionMood.angry);
    expect(reactions.moodOf(0), ReactionMood.laugh);
    expect(reactions.moodOf(1), isNull);
    await tester.pump(reactionShowDuration);
    expect(reactions.moodOf(0), isNull);
    expect(reactions.moodOf(1), ReactionMood.angry);
    await tester.pump(reactionShowDuration);
    expect(reactions.moodOf(1), isNull);
    reactions.dispose();
  });

  testWidgets('watch réagit aux changements ; réglage coupé : rien', (
    tester,
  ) async {
    final controller = _Controller();
    final reactions = GameReactions()
      ..watch<int>(
        controller,
        () => controller.value,
        (before, now) => {now: ReactionMood.kiss},
      );
    controller.bump();
    expect(reactions.moodOf(1), ReactionMood.kiss);
    reactions.clear();
    reactionStickers.value = false;
    controller.bump();
    expect(reactions.moodOf(2), isNull);
    reactions.dispose();
    controller.dispose();
  });
}
