// Emplacement « + » du tapis (#1095) : couleur du joueur, tap déclenche la pose.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_pose_slot.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('affiche un « + » à la couleur du joueur', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamiPoseSlot(width: 60, onTap: () {}),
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
          body: RamiPoseSlot(width: 60, onTap: () => taps++),
        ),
      ),
    );
    await tester.tap(find.byType(RamiPoseSlot));
    expect(taps, 1);
  });
}
