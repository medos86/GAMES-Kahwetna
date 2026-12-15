import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kahwetne/widgets/comic/halftone_overlay.dart';

void main() {
  testWidgets('la trame est peinte sous le contenu, pas par-dessus (#1829)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HalftoneBackground(
          child: ColoredBox(key: Key('content'), color: Colors.white),
        ),
      ),
    );

    final stack = tester.widget<Stack>(
      find.descendant(
        of: find.byType(HalftoneBackground),
        matching: find.byType(Stack),
      ),
    );
    // Premier enfant : la trame ; dernier enfant : le contenu (dessiné par-dessus).
    expect(stack.children.first, isA<Positioned>());
    expect(stack.children.last, isNot(isA<Positioned>()));
    expect(find.byKey(const Key('content')), findsOneWidget);
  });
}
