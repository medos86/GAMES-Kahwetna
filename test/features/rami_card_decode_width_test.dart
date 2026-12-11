// Largeur de décodage des faces Rami (#1625) : taille réelle affichée × densité d'écran.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';

void main() {
  testWidgets('la largeur de décodage suit la densité', (tester) async {
    late int px;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(devicePixelRatio: 3),
        child: Builder(
          builder: (context) {
            px = ramiCardDecodeWidth(context, 95);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(px, 285);
  });
}
