// Choix du type de partie Chkobba : cartes Solo et En ligne (#1636, #1714).
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/online/chkobba_table_cards.dart';
import 'package:kahwetne/widgets/comic_button.dart';

const _solo = ValueKey('table-card-solo');
const _online = ValueKey('table-card-online');

Widget _app({required bool online, required ValueChanged<bool> onChanged}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChkobbaTableCards(online: online, onChanged: onChanged),
      ),
    ),
  );
}

bool _isSelected(WidgetTester tester, Key key) {
  final data = tester.getSemantics(find.byKey(key)).getSemanticsData();
  return data.hasFlag(SemanticsFlag.isSelected);
}

void main() {
  testWidgets('deux cartes : Solo et En ligne', (tester) async {
    await tester.pumpWidget(_app(online: false, onChanged: (_) {}));

    expect(find.byKey(_solo), findsOneWidget);
    expect(find.byKey(_online), findsOneWidget);
    expect(find.text('Solo'), findsOneWidget);
    expect(find.text('En ligne'), findsOneWidget);
  });

  testWidgets('Solo est sélectionné quand online est faux', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(online: false, onChanged: (_) {}));

    expect(_isSelected(tester, _solo), isTrue);
    expect(_isSelected(tester, _online), isFalse);
    handle.dispose();
  });

  testWidgets(
    'segment actif sans coche, variante neutre (#1827)',
    (tester) async {
      await tester.pumpWidget(_app(online: true, onChanged: (_) {}));

      expect(find.byIcon(Icons.check_circle), findsNothing);
      final onlineBtn = tester.widget<ComicButton>(
        find.descendant(
          of: find.byKey(_online),
          matching: find.byType(ComicButton),
        ),
      );
      final soloBtn = tester.widget<ComicButton>(
        find.descendant(
          of: find.byKey(_solo),
          matching: find.byType(ComicButton),
        ),
      );
      expect(onlineBtn.variant, ComicButtonVariant.neutral);
      expect(soloBtn.variant, ComicButtonVariant.white);
    },
  );

  testWidgets('taper En ligne notifie true', (tester) async {
    bool? picked;
    final app = _app(online: false, onChanged: (v) => picked = v);
    await tester.pumpWidget(app);

    await tester.tap(find.byKey(_online));
    await tester.pumpAndSettle();

    expect(picked, isTrue);
    expect(find.text('Solo'), findsOneWidget);
  });

  testWidgets('taper Solo notifie false', (tester) async {
    bool? picked;
    final app = _app(online: true, onChanged: (v) => picked = v);
    await tester.pumpWidget(app);

    await tester.tap(find.byKey(_solo));
    await tester.pumpAndSettle();

    expect(picked, isFalse);
  });
}
