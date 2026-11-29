import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/chkobba_mascot.dart';

Widget host(Widget child) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    );

void main() {
  test('alterne entre les deux GIF', () {
    expect(ChkobbaMascot.assetFor(0), ChkobbaMascot.assets[0]);
    expect(ChkobbaMascot.assetFor(1), ChkobbaMascot.assets[1]);
    expect(ChkobbaMascot.assetFor(2), ChkobbaMascot.assets[0]);
    expect(ChkobbaMascot.assets.every((p) => p.endsWith('.webp')), isTrue);
  });

  testWidgets('transparente quand fâché ou très content', (tester) async {
    await tester.pumpWidget(host(const ChkobbaMascot(
      variant: 0,
      transparent: true,
    )));
    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, ChkobbaMascot.transparentOpacity);
  });

  testWidgets('opaque en temps normal', (tester) async {
    await tester.pumpWidget(host(const ChkobbaMascot(
      variant: 1,
      transparent: false,
    )));
    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, 1);
  });

  testWidgets('ne bloque pas les touches', (tester) async {
    await tester.pumpWidget(host(const ChkobbaMascot(
      variant: 0,
      transparent: false,
    )));
    expect(find.byType(IgnorePointer), findsWidgets);
  });
}
