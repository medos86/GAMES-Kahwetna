import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/widgets/comic/action_burst.dart';
import 'package:kahwetne/widgets/round_end_reveal.dart';
import 'package:material_ui/material_ui.dart';

/// Issue #2249 : plateau net, puis annonce, puis menu de fin.
void main() {
  late int revealed;
  late int boardTaps;

  Future<void> pump(WidgetTester tester) async {
    revealed = 0;
    boardTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => boardTaps++,
              ),
            ),
            Positioned.fill(
              child: RoundEndReveal(
                burst: 'GAGNÉ !',
                onRevealed: () => revealed++,
                child: const Center(child: Text('MENU')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('plateau net, puis annonce, puis menu', (tester) async {
    await pump(tester);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(ActionBurst), findsNothing);
    expect(find.text('MENU'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    expect(boardTaps, 0, reason: 'le plateau est bloqué');

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ActionBurst), findsOneWidget);
    expect(find.text(t('endSkip')), findsOneWidget);
    expect(find.text('MENU'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
    expect(find.byType(ActionBurst), findsNothing);
    expect(revealed, 1);
  });

  testWidgets('un toucher sur l\'annonce passe au menu', (tester) async {
    await pump(tester);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(revealed, 1);
  });

  testWidgets('démonté avant la fin : aucun minuteur ne reste', (tester) async {
    await pump(tester);
    await tester.pumpWidget(const SizedBox());
    expect(revealed, 0);
  });
}
