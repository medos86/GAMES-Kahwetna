// Table de Ludo (#1117) : un tapis, un pod par coin, plateau 3D au centre.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';
import 'package:kahwetne/features/ludo/ludo_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/widgets/felt_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tablePath = 'lib/features/ludo/ludo_parts/ludo_table.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('table : plateau portrait laissant la place aux coins', () {
    // 390 - 2 × (60 - 14 + 6) = 286.
    expect(ludoTableBoardSide(390, 600), 286);
  });

  test('table : paysage court, plateau sur toute la hauteur utile', () {
    // min(800 - 104, 360 - 12) = 348.
    expect(ludoTableBoardSide(800, 360), 348);
  });

  test('table : jamais de côté négatif sur un petit écran', () {
    expect(ludoTableBoardSide(50, 50), 0);
  });

  test('table : plateau basculé en 3D sur le tapis', () {
    final source = File(_tablePath).readAsStringSync();
    expect(source.contains('setEntry(3, 2'), isTrue);
    expect(source.contains('rotateX('), isTrue);
  });

  testWidgets('table : un tapis et quatre pods', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: LudoScreen(difficulty: Difficulty.facile, players: 2),
      ),
    );
    await tester.pump();

    expect(find.byType(FeltPanel), findsOneWidget);
    expect(find.byType(LudoDie), findsAtLeastNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
