import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_score_table.dart';

RamiScoreColumn _col(
  String name,
  int total,
  List<int> rounds, {
  bool leader = false,
}) {
  return RamiScoreColumn(
    label: name,
    total: total,
    rounds: rounds,
    leader: leader,
  );
}

Widget _host(Widget child, {Size size = const Size(360, 780)}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(
        body: SizedBox(
          width: size.width,
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'chaque manche a un numéro court et les points de chaque joueur',
    (tester) async {
      await tester.pumpWidget(
        _host(
          RamiScoreTable(
            columns: [
              _col('medos', 7, [9, -10, 17]),
              _col('Astro Lina', 133, [12, 23, 31]),
            ],
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.textContaining('Manche'), findsNothing);
      expect(find.text('-10'), findsOneWidget);
      expect(find.text('31'), findsOneWidget);
      expect(find.text('133'), findsOneWidget);
    },
  );

  testWidgets(
    'un joueur sans manche jouée affiche un tiret',
    (tester) async {
      await tester.pumpWidget(
        _host(
          RamiScoreTable(
            columns: [
              _col('A', 5, [5, 0]),
              _col('B', 3, [3]),
            ],
          ),
        ),
      );
      expect(find.text('–'), findsOneWidget);
    },
  );

  testWidgets(
    'toucher un en-tête appelle onTapColumn avec son index',
    (tester) async {
      int? tapped;
      await tester.pumpWidget(
        _host(
          RamiScoreTable(
            columns: [
              _col('A', 1, [1]),
              _col('B', 2, [2]),
            ],
            onTapColumn: (i) => tapped = i,
          ),
        ),
      );
      await tester.tap(find.text('B'));
      expect(tapped, 1);
    },
  );

  testWidgets(
    'le leader a son en-tête en or',
    (tester) async {
      await tester.pumpWidget(
        _host(
          RamiScoreTable(
            columns: [
              _col('A', 1, [1], leader: true),
              _col('B', 9, [9]),
            ],
          ),
        ),
      );
      final header = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('A'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (header.decoration! as BoxDecoration).color,
        const Color(0xFFFFE16B),
      );
    },
  );

  testWidgets(
    '8 manches et 4 joueurs tiennent sur un écran de 360 px',
    (tester) async {
      final rounds = [for (var i = 0; i < 8; i++) 100 - i * 7];
      await tester.pumpWidget(
        _host(
          RamiScoreTable(
            maxBodyHeight: 300,
            columns: [
              _col('medos', 500, rounds),
              _col('Astro Lina', 501, rounds),
              _col('Surfy', 502, rounds),
              _col('Don Cigare', 503, rounds),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
