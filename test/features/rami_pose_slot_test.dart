// Emplacement « + » du tapis (#1095) : couleur du joueur, tap déclenche la pose.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_pose_slot.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('affiche un « + » à la couleur du joueur', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamiPoseSlot(width: 60, height: 84, onTap: () {}),
        ),
      ),
    );
    expect(find.byIcon(Icons.add), findsOneWidget);
    final icon = tester.widget<Icon>(find.byIcon(Icons.add));
    expect(icon.color, ramiPoseSlotColor);
  });

  testWidgets('un tap appelle onTap une fois', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamiPoseSlot(width: 60, height: 84, onTap: () => taps++),
        ),
      ),
    );
    await tester.tap(find.byType(RamiPoseSlot));
    expect(taps, 1);
  });

  testWidgets(
    'la couche de pose est semi-transparente et un tap appelle onTap',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RamiPoseOverlay(width: 60, height: 84, onTap: () => taps++),
          ),
        ),
      );
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(RamiPoseOverlay),
              matching: find.byType(Container),
            )
            .first,
      );
      final alpha = box.color!.a;
      expect(alpha, greaterThan(0));
      expect(alpha, lessThan(1));
      await tester.tap(find.byType(RamiPoseOverlay));
      expect(taps, 1);
    },
  );

  testWidgets(
    'le « + » occupe la largeur et la hauteur demandées (#1352)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RamiPoseOverlay(width: 400, height: 100, onTap: () {}),
          ),
        ),
      );
      final size = tester.getSize(find.byType(RamiPoseSlot));
      expect(size.width, 400);
      expect(size.height, 100);
    },
  );

  testWidgets(
    'le « + » couvre tout le tapis, du haut au bas (#1373)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              key: const ValueKey('tapis'),
              width: 360,
              height: 500,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RamiPoseOverlay(
                      width: 360,
                      height: 500,
                      onTap: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final slot = tester.getRect(find.byType(RamiPoseSlot));
      final table = tester.getRect(find.byKey(const ValueKey('tapis')));
      expect(slot.top, table.top);
      expect(slot.bottom, table.bottom);
      expect(slot.height, 500);
    },
  );
}
