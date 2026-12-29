import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_frame_gauge.dart';
import 'package:kahwetne/game/ludo.dart';
import 'package:material_ui/material_ui.dart';

/// Pions rouges placés aux progressions données, les autres en base.
LudoState _state(Map<String, int> progress) {
  final s = newLudoGame();
  return s.copyWith(
    tokens: [
      for (final k in s.tokens)
        k.copyWith(progress: progress[k.id] ?? k.progress),
    ],
  );
}

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: SizedBox(width: 300, height: 300, child: child)),
        ),
      ),
    );

void main() {
  test('avancée d une couleur sur 4 x 57 cases', () {
    final game = _state({'red-0': 57, 'red-1': 57});
    expect(ludoColorProgress(game, LudoColor.red), 0.5);
    expect(ludoColorProgress(game, LudoColor.green), 0);
  });

  test('chaque quart reste dans sa moitié du cadre', () {
    const size = Size(200, 200);
    final red = ludoGaugePath(size, LudoColor.red).getBounds();
    final yellow = ludoGaugePath(size, LudoColor.yellow).getBounds();
    expect(red.right, lessThanOrEqualTo(100));
    expect(yellow.left, greaterThanOrEqualTo(100));
  });

  testWidgets('une jauge par joueur présent, remplie selon le jeu',
      (tester) async {
    await _pump(
      tester,
      LudoFrameGauge(
        game: _state({'red-0': 57}),
        colors: const {
          LudoColor.red: Color(0xFFFF0000),
          LudoColor.green: Color(0xFF00FF00),
          LudoColor.yellow: Color(0xFFFFFF00),
          LudoColor.blue: Color(0xFF0000FF),
        },
      ),
    );
    await tester.pumpAndSettle();
    final paint = tester.widget<CustomPaint>(
      find.byKey(const ValueKey('ludo-gauge:red')),
    );
    expect((paint.painter! as LudoGaugePainter).ratio, closeTo(0.25, 0.001));
    expect(find.byKey(const ValueKey('ludo-gauge:blue')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('ampoules allumées selon l avancée', () {
    expect(ludoLitBulbs(0), 0);
    expect(ludoLitBulbs(0.001), 1);
    expect(ludoLitBulbs(0.5), ludoBulbsPerColor ~/ 2);
    expect(ludoLitBulbs(0.999), ludoBulbsPerColor - 1);
    expect(ludoLitBulbs(1), ludoBulbsPerColor);
  });

  testWidgets('le cadre dessine des ampoules rondes', (tester) async {
    await _pump(
      tester,
      const CustomPaint(
        key: ValueKey('bulbs'),
        painter: LudoGaugePainter(
          ratio: 1,
          color: LudoColor.red,
          fill: Color(0xFFFF0000),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('bulbs')),
      paints
        ..circle(radius: 4.5)
        ..circle(color: const Color(0xFFFF0000)),
    );
  });
}
