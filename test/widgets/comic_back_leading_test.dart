import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/widgets/comic/comic_back_leading.dart';
import 'package:kahwetne/widgets/comic/comic_nav_pill.dart';
import 'package:kahwetne/widgets/comic/comic_panel.dart';

// Retour unifié : pastille BD jaune, et retour à l'écran précédent au toucher.
void main() {
  testWidgets('pastille BD jaune à contour d\'encre', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ComicBackLeading())),
    );
    final panel = tester.widget<ComicPanel>(find.byType(ComicPanel));
    expect(panel.color, ComicNavPill.fill);
    expect(panel.outlineColor, ComicNavPill.outline);
  });

  testWidgets('revient à l\'écran précédent au toucher', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(
                      leading: const ComicBackLeading(),
                      leadingWidth: 140,
                    ),
                    body: const Text('detail'),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);
    await tester.tap(find.byType(ComicBackLeading));
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('onBack personnalisé est appelé', (tester) async {
    var called = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ComicBackLeading(onBack: () => called = true),
        ),
      ),
    );
    await tester.tap(find.byType(ComicBackLeading));
    expect(called, isTrue);
  });
}
