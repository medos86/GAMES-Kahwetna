import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/app/fresh_start.dart';

void main() {
  testWidgets('remplace toutes les pages par le nouvel écran', (tester) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: key, home: const Text('ancien menu')),
    );
    key.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('réglages')),
    );
    await tester.pumpAndSettle();

    replaceAllRoutes(key.currentState!, (_) => const Text('pseudo'));
    await tester.pumpAndSettle();

    expect(find.text('pseudo'), findsOneWidget);
    expect(key.currentState!.canPop(), isFalse);
  });
}
