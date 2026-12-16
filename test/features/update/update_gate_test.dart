import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/core/update/update_policy.dart';
import 'package:kahwetne/features/update/update_gate.dart';

Widget _app(Future<UpdateKind> Function() check) {
  return MaterialApp(
    home: UpdateGate(
      check: check,
      child: const Scaffold(body: Text('ACCUEIL')),
    ),
  );
}

void main() {
  testWidgets('sans mise à jour : accueil affiché', (tester) async {
    await tester.pumpWidget(_app(() async => UpdateKind.none));
    await tester.pumpAndSettle();
    expect(find.text('ACCUEIL'), findsOneWidget);
    expect(find.text(Strings.updateTitleForced), findsNothing);
    expect(find.text(Strings.updateTitleSoft), findsNothing);
  });

  testWidgets('majeure : écran bloquant, pas de Plus tard', (tester) async {
    await tester.pumpWidget(_app(() async => UpdateKind.forced));
    await tester.pumpAndSettle();
    expect(find.text(Strings.updateTitleForced), findsOneWidget);
    expect(find.text(Strings.updateButton), findsOneWidget);
    expect(find.text(Strings.updateLater), findsNothing);
    expect(find.text('ACCUEIL'), findsNothing);
  });

  testWidgets('mineure : dialogue fermable, accueil derrière', (tester) async {
    await tester.pumpWidget(_app(() async => UpdateKind.soft));
    await tester.pumpAndSettle();
    expect(find.text(Strings.updateTitleSoft), findsOneWidget);
    expect(find.text(Strings.updateLater), findsOneWidget);

    await tester.tap(find.text(Strings.updateLater));
    await tester.pumpAndSettle();
    expect(find.text(Strings.updateTitleSoft), findsNothing);
    expect(find.text('ACCUEIL'), findsOneWidget);
  });
}
