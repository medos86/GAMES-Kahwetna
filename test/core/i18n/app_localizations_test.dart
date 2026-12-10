import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_localizations.dart';
import 'package:kahwetne/core/multiplayer/pseudo.dart';
import 'package:kahwetne/features/menu/online/online_play_screen.dart';

class _MemoryPseudoStore implements PseudoStore {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String pseudo) async {}
}

void main() {
  testWidgets(
    "l'app avec ses délégués de localisation affiche le champ pseudo sans erreur (#1436)",
    (tester) async {
      // Même configuration que MaterialApp dans lib/main.dart : aucun délégué ajouté par le test.
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: kAppLocalizationsDelegates,
          home: OnlinePlayScreen(pseudoStore: _MemoryPseudoStore()),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('pseudo-field')), findsOneWidget);
      expect(find.byKey(const Key('pseudo-continue')), findsOneWidget);
    },
  );
}
