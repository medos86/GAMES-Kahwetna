// Coinche et Rami affichés depuis les quatre sièges (#2360).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';
import 'package:kahwetne/game/table_seats.dart';
import 'package:kahwetne/widgets/turn_avatar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _size = Size(390, 844);

Future<void> _pump(WidgetTester tester, Widget screen) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = _size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      home: screen,
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _close(WidgetTester tester) async {
  final error = tester.takeException();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
  expect(error, isNull);
}

/// Vérifie qu'un point est du côté de la position [position] (0 = en bas).
void _expectAt(Offset point, int position) {
  switch (position) {
    case 0:
      expect(point.dy, greaterThan(_size.height / 2));
    case 1:
      expect(point.dx, lessThan(_size.width / 3));
    case 2:
      expect(point.dy, lessThan(_size.height / 2));
      expect(point.dx, closeTo(_size.width / 2, 40));
    case 3:
      expect(point.dx, greaterThan(_size.width * 2 / 3));
  }
}

void main() {
  // Le siège 0 commence dans les deux jeux : on vérifie où il s'affiche.
  for (var local = 0; local < 4; local++) {
    final table = TableSeats.online(local: local);

    testWidgets('Coinche depuis le siège $local', (tester) async {
      await _pump(
        tester,
        CoincheScreen(
          difficulty: Difficulty.moyen,
          targetScore: 1000,
          seats: table,
        ),
      );
      final active = find.byWidgetPredicate(
        (w) => w is TurnAvatar && w.active,
      );
      expect(active, findsOneWidget);
      _expectAt(tester.getCenter(active), table.positionOf(0));
      final mine = find.byWidgetPredicate(
        (w) => w is TurnAvatar && w.semanticLabel == 'Toi',
      );
      expect(tester.getCenter(mine).dy, greaterThan(_size.height / 2));
      await _close(tester);
    });

    testWidgets('Rami depuis le siège $local', (tester) async {
      await _pump(
        tester,
        RamiScreen(
          difficulty: Difficulty.moyen,
          targetScore: 100,
          seats: table,
        ),
      );
      expect(find.byType(RamiSeatBadge), findsNWidgets(4));
      final active = find.byWidgetPredicate(
        (w) => w is RamiSeatBadge && w.active,
      );
      expect(active, findsOneWidget);
      _expectAt(tester.getCenter(active), table.positionOf(0));
      final mine = find.byWidgetPredicate(
        (w) => w is RamiSeatBadge && w.name == 'Toi',
      );
      expect(tester.getCenter(mine).dy, greaterThan(_size.height / 2));
      await _close(tester);
    });
  }
}
