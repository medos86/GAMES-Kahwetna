// Salle d'attente : partage, copie et annulation de la table (#1637).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_view.dart';
import 'package:kahwetne/features/chkobba/online/online_phase.dart';

Widget _app({Future<void> Function()? onCancel}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            key: const Key('open'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => OnlineChkobbaView(
                  roomCode: 'ABC23',
                  phase: OnlinePhase.waitingOpponent,
                  onCancel: onCancel,
                ),
              ),
            ),
            child: const Text('ouvrir'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('la table en attente affiche le code et les boutons d\'invitation',
      (tester) async {
    await tester.pumpWidget(_app(onCancel: () async {}));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('online-room-code')), findsOneWidget);
    expect(find.byKey(const Key('invite-share')), findsOneWidget);
    expect(find.byKey(const Key('invite-copy')), findsOneWidget);
    expect(find.byKey(const Key('invite-cancel')), findsOneWidget);
  });

  testWidgets('annuler la table appelle onCancel et revient à l\'accueil',
      (tester) async {
    var cancelled = false;
    await tester.pumpWidget(_app(onCancel: () async => cancelled = true));
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('invite-cancel')));
    await tester.pumpAndSettle();

    expect(cancelled, isTrue);
    expect(find.byKey(const Key('open')), findsOneWidget);
  });

  testWidgets('sans onCancel, pas de bouton Annuler', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('invite-cancel')), findsNothing);
  });
}
