import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/wallet/ad_notice_toast.dart';

void main() {
  testWidgets(
    'le label apparaît puis disparaît après le maintien',
    (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              key: const ValueKey('go'),
              onPressed: () =>
                  showAdNotice(context, 'Hors ligne', isError: true),
              child: const Text('go'),
            ),
          ),
        ),
      ));
      await tester.tap(find.byKey(const ValueKey('go')));
      await tester.pump();
      expect(find.text('Hors ligne'), findsOneWidget);

      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Hors ligne'), findsNothing);
    },
  );

  testWidgets('sans Overlay : aucun crash', (tester) async {
    await tester.pumpWidget(Builder(
      builder: (context) {
        showAdNotice(context, 'x', isError: false);
        return const SizedBox();
      },
    ));
    expect(tester.takeException(), isNull);
  });
}
