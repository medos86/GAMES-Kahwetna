import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/online/online_play_button.dart';

void main() {
  group('Bouton « Jouer en ligne » dans le menu Chkobba (#1418)', () {
    testWidgets('affiche le libellé et ouvre l\'écran en ligne au toucher',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OnlinePlayButton(
              openScreen: (_) => const Text('ecran-en-ligne'),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('online-play-button')), findsOneWidget);
      expect(find.text('Jouer en ligne'), findsOneWidget);

      await tester.tap(find.byKey(const Key('online-play-button')));
      await tester.pumpAndSettle();

      expect(find.text('ecran-en-ligne'), findsOneWidget);
    });
  });
}
