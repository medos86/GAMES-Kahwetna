// Issue #1765 : le gif de fin de match Domino doit être affiché (victoire ou défaite).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_end_gif.dart';

Future<void> _pump(WidgetTester tester, {required bool won}) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: DominoEndGif(won: won),
    ),
  );
}

void main() {
  testWidgets('affiche le gif de victoire', (tester) async {
    await _pump(tester, won: true);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/domino_end/domino_win.webp',
    );
  });

  testWidgets('affiche le gif de défaite', (tester) async {
    await _pump(tester, won: false);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/domino_end/domino_lose.webp',
    );
  });

  test('les chemins pointent vers le dossier des gifs de fin', () {
    expect(
      DominoEndGif.assetFor(won: true),
      'assets/images/domino_end/domino_win.webp',
    );
    expect(
      DominoEndGif.assetFor(won: false),
      'assets/images/domino_end/domino_lose.webp',
    );
  });
}
