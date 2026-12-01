import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/settings/avatar_picker.dart';
import 'package:kahwetne/widgets/avatar_view.dart';
import 'package:material_ui/material_ui.dart';

/// Issue #1212 : fond calme lisible, sélection visible, aperçu présent.
void main() {
  test('le texte encre reste lisible (WCAG AA, 4.5:1) sur le fond calme', () {
    expect(
      contrastRatio(ComicPalette.ink, ComicPalette.calmSkyTop),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(ComicPalette.ink, ComicPalette.calmMintBottom),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('le contour de sélection bleu se distingue des cartes (3:1)', () {
    expect(
      contrastRatio(ComicPalette.tunisBlue, ComicPalette.tileFill),
      greaterThanOrEqualTo(3),
    );
  });

  testWidgets('une seule coche : la sélection suit le tap (#1212)', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAvatarPicker(context, currentId: 'cat'),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Actuel'), findsOneWidget);

    await tester.tap(
      find.byWidgetPredicate((w) => w is AvatarView && w.avatarId == 'lion'),
    );
    await tester.pump();
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Aperçu'), findsOneWidget);
  });
}
