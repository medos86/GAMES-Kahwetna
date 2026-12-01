import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/stats/widgets/activity_heatmap.dart';
import 'package:kahwetne/features/stats/widgets/score_line_chart.dart';
import 'package:kahwetne/features/stats/widgets/stat_kpi_card.dart';
import 'package:kahwetne/features/stats/widgets/win_bar_chart.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );

void main() {
  colorblindBarTest();
  test('activityLevel : 0 sans activité, 1 à 4 proportionnels', () {
    expect(activityLevel(0, 10), 0);
    expect(activityLevel(3, 0), 0);
    expect(activityLevel(10, 10), 4);
    expect(activityLevel(1, 10), 1);
    expect(activityLevel(50, 10), 4);
  });

  testWidgets('StatKpiCard expose la variation', (tester) async {
    await tester.pumpWidget(_host(
      const StatKpiCard(label: 'Victoires', value: '62 %', trend: 4),
    ));
    expect(find.text('Victoires'), findsOneWidget);
    expect(find.text('62 %'), findsOneWidget);
    expect(find.text('+4'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(StatKpiCard)).label,
      contains('variation +4'),
    );
  });

  testWidgets('StatKpiCard sans variation', (tester) async {
    await tester.pumpWidget(_host(
      const StatKpiCard(label: 'Parties', value: '12'),
    ));
    expect(find.text('12'), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('ScoreLineChart se dessine sans erreur, vide ou non',
      (tester) async {
    await tester.pumpWidget(_host(const ScoreLineChart(values: [])));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(_host(const ScoreLineChart(values: [5])));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(_host(const ScoreLineChart(values: [3, 9, 6])));
    expect(tester.takeException(), isNull);
    expect(
      tester.getSemantics(find.byType(ScoreLineChart)).label,
      contains('3 parties, minimum 3, maximum 9'),
    );
  });

  testWidgets('WinBarChart affiche libellés et valeurs', (tester) async {
    await tester.pumpWidget(_host(const WinBarChart(data: [
      WinBarDatum(label: 'Facile', ratio: 0.8, valueText: '8/10'),
      WinBarDatum(label: 'Difficile', ratio: 0.2, valueText: '2/10'),
    ])));
    expect(find.text('● Facile'), findsOneWidget);
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('ActivityHeatmap dessine 7 lignes de cases sans erreur',
      (tester) async {
    final today = DateTime(2026, 12, 1);
    await tester.pumpWidget(_host(ActivityHeatmap(
      countsByDay: {today: 3, DateTime(2026, 11, 30): 1},
      today: today,
      weeks: 4,
    )));
    expect(tester.takeException(), isNull);
    expect(find.byType(Container), findsNWidgets(28));
  });
}

void colorblindBarTest() {
  testWidgets('WinBarChart ajoute un symbole', (tester) async {
    await tester.pumpWidget(_host(const WinBarChart(
      colorblind: true,
      data: [WinBarDatum(label: 'Facile', ratio: 1, valueText: '1/1')],
    )));
    expect(find.text('● Facile'), findsOneWidget);
  });
}
