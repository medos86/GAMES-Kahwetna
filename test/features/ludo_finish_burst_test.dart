import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_screen.dart';
import 'package:kahwetne/game/ludo.dart';

// Galipette d'arrivée dans la couleur du joueur (#2171).
void main() {
  test('ludoNewlyFinished renvoie seulement les nouvelles arrivées', () {
    expect(
      ludoNewlyFinished([LudoColor.red], [LudoColor.red, LudoColor.blue]),
      [LudoColor.blue],
    );
    expect(ludoNewlyFinished([LudoColor.red], [LudoColor.red]), isEmpty);
  });

  test('ludoNewlyFinished garde l ordre d arrivée', () {
    expect(
      ludoNewlyFinished(
        const [],
        [LudoColor.yellow, LudoColor.green, LudoColor.red],
      ),
      [LudoColor.yellow, LudoColor.green, LudoColor.red],
    );
  });

  test('ludoBurstAngles répartit les éclats sur un tour complet', () {
    final angles = ludoBurstAngles(kLudoBurstParticleCount);
    expect(angles.length, kLudoBurstParticleCount);
    expect(angles.first, 0);
    expect(angles.last, lessThan(2 * 3.141592653589793));
  });

  testWidgets('la galipette se termine une seule fois, après sa durée', (
    tester,
  ) async {
    var done = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            LudoFinishBurst(
              fill: const Color(0xFF1E6FE0),
              onDone: () => done++,
            ),
          ],
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));
    expect(done, 0);

    await tester.pump(kLudoFinishBurstDuration);
    await tester.pump();
    expect(done, 1);
  });
}
