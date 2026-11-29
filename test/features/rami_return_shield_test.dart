import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/features/rami/rami_action_button.dart';
import 'package:kahwetne/features/rami/rami_min_opening_shield.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #900 : bouton « remettre » en icône seule ; bouclier seul en bas à droite du tapis.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('bouton remettre : icône seule (pas de libellé visible)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RamiActionButton(
            label: 'Remettre',
            icon: Icons.undo,
            onTap: _noop,
            iconOnly: true,
          ),
        ),
      ),
    );
    expect(find.text('Remettre'), findsNothing);
    expect(find.byIcon(Icons.undo), findsOneWidget);
    expect(find.byType(Tooltip), findsOneWidget);
  });

  testWidgets('bouclier : seul en bas à droite du tapis', (tester) async {
    tester.view.physicalSize = const Size(360, 780) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
      ),
    );
    await tester.pump();

    final shield = find.byKey(const Key('ramiMinOpeningShield'));
    expect(shield, findsOneWidget);
    final size = tester.getSize(find.byType(RamiMinOpeningShield));
    expect(size, const Size(30, 36));
    final screen = tester.getRect(find.byType(RamiScreen));
    final rect = tester.getRect(shield);
    expect(rect.right, greaterThan(screen.center.dx));
    expect(rect.bottom, greaterThan(screen.center.dy));
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
