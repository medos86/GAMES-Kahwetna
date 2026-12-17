// Tests du fond en dégradé BD (issue #1934) : le dégradé et la trame de points sont posés sous le contenu.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/comic/comic_gradient_backdrop.dart';
import 'package:kahwetne/widgets/comic/halftone_overlay.dart';

void main() {
  testWidgets('contenu et trame, touches non bloquées', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: ComicGradientBackdrop(
        child: Center(
          child: TextButton(onPressed: () => taps++, child: const Text('ok')),
        ),
      ),
    ));
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is HalftonePainter,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('ok'));
    expect(taps, 1);
  });

  test('les deux couleurs du dégradé sont différentes', () {
    expect(
      ComicGradientBackdrop.gradientTop,
      isNot(ComicGradientBackdrop.gradientBottom),
    );
  });
}
