import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/comic/comic_message.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';
import 'package:kahwetne/widgets/comic_button.dart';

void main() {
  testWidgets('affiche le message dans une case BD centrée, fermée par OK',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showComicMessage(context, 'Joueur pas en ligne'),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Joueur pas en ligne'), findsOneWidget);
    expect(find.byType(ComicPanel), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.byType(ComicButton));
    await tester.pumpAndSettle();

    expect(find.text('Joueur pas en ligne'), findsNothing);
  });
}
