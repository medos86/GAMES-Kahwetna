import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/widgets/card_flight.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Avance le temps par pas de 50 ms, comme des images réelles.
Future<void> _pumpFor(WidgetTester tester, Duration total) async {
  final steps = total.inMilliseconds ~/ 50;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = true;
  });

  tearDown(() => cardAnimations.value = false);

  testWidgets('avec after : la carte attend puis vole',
      (tester) async {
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
    final gate = Completer<void>();
    final done = flyCard(
      context: context,
      from: const Rect.fromLTWH(0, 0, 40, 60),
      to: () => const Rect.fromLTWH(200, 200, 40, 60),
      duration: const Duration(milliseconds: 300),
      hold: true,
      after: gate.future,
      child: const SizedBox(key: ValueKey('vol'), width: 40, height: 60),
    );

    // Tant que after n'est pas fini, la carte ne bouge pas (pas de vol).
    await _pumpFor(tester, const Duration(milliseconds: 500));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('vol'))),
      const Offset(0, 0),
    );

    // Dès que after est fini, la carte part vers sa cible.
    gate.complete();
    await _pumpFor(tester, const Duration(milliseconds: 150));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('vol'))).dx,
      greaterThan(0),
    );

    await _pumpFor(tester, const Duration(milliseconds: 400));
    await done;
    expect(find.byKey(const ValueKey('vol')), findsNothing);
  });
}
