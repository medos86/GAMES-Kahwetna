import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_frame_gauge.dart';
import 'package:kahwetne/features/coinche/coinche_round_meter.dart';
import 'package:kahwetne/features/coinche/coinche_score_pop.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:kahwetne/widgets/frame_gauge.dart';
import 'package:material_ui/material_ui.dart';

// Score de manche intégré au plateau : cadre-jauge et « +N ».
RoundState _round({int ns = 0, int ew = 0}) =>
    dealRound(Seat.east, () => 0.5).copyWith(
      phase: CoinchePhase.playing,
      contract: const Contract(
        seat: Seat.south,
        value: 90,
        mode: Suit.coupes,
        multiplier: 1,
      ),
      pointsWon: {Team.ns: ns, Team.ew: ew},
    );

FrameGaugePainter _painter(WidgetTester tester, String team) =>
    tester.widget<CustomPaint>(find.byKey(ValueKey('gauge:$team'))).painter!
        as FrameGaugePainter;

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SizedBox(width: 320, height: 400, child: child)),
      ),
    );

void main() {
  testWidgets('le cadre se remplit selon points / objectif', (tester) async {
    await _pump(tester, CoincheFrameGauge(round: _round(ns: 45, ew: 200)));
    await tester.pumpAndSettle();
    expect(_painter(tester, 'ns').ratio, closeTo(0.5, 0.001));
    expect(_painter(tester, 'ns').left, isTrue);
    expect(_painter(tester, 'ew').ratio, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pas de jauge pendant les enchères', (tester) async {
    await _pump(
      tester,
      CoincheFrameGauge(round: dealRound(Seat.east, () => 0.5)),
    );
    expect(find.byKey(const ValueKey('gauge:ns')), findsNothing);
  });

  test('chaque moitié va du bas-centre au haut, de son côté', () {
    const size = Size(300, 400);
    final us = frameGaugePath(size, left: true).getBounds();
    final them = frameGaugePath(size, left: false).getBounds();
    expect(us.right, 150);
    expect(us.left, 4);
    expect(them.left, 150);
    expect(them.right, 296);
    expect(us.height, 392);
  });

  testWidgets('« +N » jaillit quand les points montent', (tester) async {
    await _pump(tester, const CoincheScorePop(points: 10));
    expect(find.textContaining('+'), findsNothing);
    await _pump(tester, const CoincheScorePop(points: 24));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('+14'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('+14'), findsNothing);
  });

  testWidgets('les plaques sont dans les deux coins hauts', (tester) async {
    await _pump(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: CoincheRoundMeter(round: _round(ns: 54, ew: 32)),
      ),
    );
    await tester.pumpAndSettle();
    final us = tester.getRect(find.byKey(const ValueKey('meter:ns')));
    final them = tester.getRect(find.byKey(const ValueKey('meter:ew')));
    expect(us.left, 0);
    expect(them.right, 320);
    expect(them.left - us.right, greaterThan(90));
  });
}
