// Issue #1760 : le gif de fin de partie Chkobba doit être affiché (victoire ou défaite).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_end_gif.dart';

Future<void> _pump(WidgetTester tester, {required bool won}) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ChkobbaEndGif(won: won),
    ),
  );
}

void main() {
  testWidgets('affiche le gif de victoire', (tester) async {
    await _pump(tester, won: true);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/chkobba_end/chkobba_win.webp',
    );
  });

  testWidgets('affiche le gif de défaite', (tester) async {
    await _pump(tester, won: false);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/chkobba_end/chkobba_lose.webp',
    );
  });

  test('les chemins pointent vers le dossier des gifs de fin', () {
    expect(
      ChkobbaEndGif.assetFor(won: true),
      'assets/images/chkobba_end/chkobba_win.webp',
    );
    expect(
      ChkobbaEndGif.assetFor(won: false),
      'assets/images/chkobba_end/chkobba_lose.webp',
    );
  });
}
