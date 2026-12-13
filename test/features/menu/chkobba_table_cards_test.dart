// Choix du type de partie Chkobba : cartes Solo et En ligne (#1636, #1714).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/online/chkobba_table_cards.dart';

Widget _app({required bool online, required ValueChanged<bool> onChanged}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChkobbaTableCards(online: online, onChanged: onChanged),
      ),
    ),
  );
}

void main() {
  testWidgets('deux cartes : Solo et En ligne', (tester) async {
    await tester.pumpWidget(_app(online: false, onChanged: (_) {}));

    expect(find.byKey(const ValueKey('table-card-solo')), findsOneWidget);
    expect(find.byKey(const ValueKey('table-card-online')), findsOneWidget);
    expect(find.text('Solo'), findsOneWidget);
    expect(find.text('En ligne'), findsOneWidget);
  });

  testWidgets('Solo est sélectionné quand online est faux', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(online: false, onChanged: (_) {}));

    final solo = tester.getSemantics(find.byKey(const ValueKey('table-card-solo')));
    final online = tester.getSemantics(find.byKey(const ValueKey('table-card-online')));
    expect(solo.getSemanticsData().hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(online.getSemanticsData().hasFlag(SemanticsFlag.isSelected), isFalse);
    handle.dispose();
  });

  testWidgets('taper En ligne notifie true sans changer d\'écran', (tester) async {
    bool? picked;
    await tester.pumpWidget(_app(online: false, onChanged: (v) => picked = v));

    await tester.tap(find.byKey(const ValueKey('table-card-online')));
    await tester.pumpAndSettle();

    expect(picked, isTrue);
    expect(find.text('Solo'), findsOneWidget);
  });

  testWidgets('taper Solo notifie false', (tester) async {
    bool? picked;
    await tester.pumpWidget(_app(online: true, onChanged: (v) => picked = v));

    await tester.tap(find.byKey(const ValueKey('table-card-solo')));
    await tester.pumpAndSettle();

    expect(picked, isFalse);
  });
}
