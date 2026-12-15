// Vol d'une carte redessinée à sa taille du moment : une pierre qui passe de
// verticale à horizontale ne doit jamais être étirée (pips déformés).
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/widgets/card_flight.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<BuildContext> _pumpApp(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (ctx) {
          context = ctx;
          return const Scaffold(body: SizedBox());
        },
      ),
    ),
  );
  return context;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = true;
  });

  testWidgets('vol vertical vers horizontal sans étirement', (tester) async {
    final context = await _pumpApp(tester);
    final sizes = <Size>[];
    const from = Rect.fromLTWH(0, 0, 40, 60);
    const to = Rect.fromLTWH(200, 200, 120, 40);

    final done = flyCard(
      context: context,
      from: from,
      to: () => to,
      duration: const Duration(milliseconds: 300),
      curve: Curves.linear,
      sizedChild: (size) {
        sizes.add(size);
        return const SizedBox.expand(
          key: ValueKey('vol'),
          child: ColoredBox(color: Colors.red),
        );
      },
    );

    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const ValueKey('vol')).evaluate().isEmpty) break;
      // Le rendu doit avoir exactement la taille demandée : aucune mise à l'échelle.
      expect(
        tester.getSize(find.byKey(const ValueKey('vol'))),
        sizes.last,
      );
    }

    expect(sizes.length, greaterThan(2));
    expect(sizes.first.width, closeTo(from.width, 0.01));
    expect(sizes.first.height, closeTo(from.height, 0.01));
    // Interpolation linéaire : largeur 40 -> 120, hauteur 60 -> 40.
    for (final size in sizes) {
      final t = (size.width - from.width) / (to.width - from.width);
      expect(
        size.height,
        closeTo(from.height + (to.height - from.height) * t, 0.01),
      );
    }

    await tester.pump(const Duration(milliseconds: 400));
    await done;
    expect(find.byKey(const ValueKey('vol')), findsNothing);
  });
}
