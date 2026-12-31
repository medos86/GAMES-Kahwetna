// Zoom et bord du tapis recalculés ensemble (#1028), zoom en largeur seulement (#1036).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_chain_layout.dart';

void main() {
  const width = 360.0;
  const height = 600.0;
  final unit = width / 6;

  test('#1028 : la chaîne commence à taille pleine', () {
    final fitted = layoutChainFitted(
      count: 1,
      openIndex: 0,
      width: width,
      height: height,
      unit: unit,
    );
    expect(fitted.scale, 1.0);
  });

  test('#1028 : la chaîne tient toujours en largeur', () {
    for (var n = 1; n <= 60; n++) {
      for (var open = 0; open < n; open += 3) {
        final fitted = layoutChainFitted(
          count: n,
          openIndex: open,
          width: width,
          height: height,
          unit: unit,
        );
        final s = fitted.scale;
        expect(s > 0 && s <= 1.0, isTrue, reason: 'zoom $s (n=$n)');
        var minX = 0;
        var maxX = 0;
        for (final slot in fitted.slots) {
          minX = minX < slot.x ? minX : slot.x;
          maxX = maxX > slot.x + slot.width ? maxX : slot.x + slot.width;
        }
        expect((maxX - minX) * unit * s <= width + 1e-6, isTrue,
            reason: 'débordement en largeur (n=$n, open=$open)');
      }
    }
  });

  test('#1028 : le zoom baisse quand la chaîne grandit', () {
    final few = layoutChainFitted(
      count: 2,
      openIndex: 0,
      width: width,
      height: height,
      unit: unit,
    );
    final many = layoutChainFitted(
      count: 40,
      openIndex: 20,
      width: width,
      height: height,
      unit: unit,
    );
    expect(many.scale < few.scale, isTrue);
  });

  test('#1028 : le bord du tapis suit le zoom', () {
    expect(chainEdgeAtZoom(width: width, unit: unit, zoom: 1.0), 5);
    expect(chainEdgeAtZoom(width: width, unit: unit, zoom: 0.5), 5);
    expect(chainEdgeAtZoom(width: width, unit: unit, zoom: 0.25), 11);
  });

  test('#1043 : la chaîne tient toujours en hauteur, sans défilement', () {
    for (var n = 1; n <= 80; n += 3) {
      for (var open = 0; open < n; open += 4) {
        final fitted = layoutChainFitted(
          count: n,
          openIndex: open,
          width: width,
          height: height,
          unit: unit,
        );
        final s = fitted.scale;
        expect(s > 0 && s <= 1.0, isTrue, reason: 'zoom $s (n=$n)');
        final halfH = chainHalfHeight(slots: fitted.slots, unit: unit * s);
        expect(2 * halfH <= height + 1e-6, isTrue,
            reason: 'débordement en hauteur (n=$n, open=$open)');
      }
    }
  });

  test('#1043 : la chaîne longue est réduite pour tenir dans la hauteur', () {
    final fitted = layoutChainFitted(
      count: 60,
      openIndex: 30,
      width: width,
      height: height,
      unit: unit,
    );
    expect(fitted.scale < 1.0, isTrue);
  });

  test('#2372 : une chaîne longue remplit toute la largeur', () {
    for (var h = 320.0; h <= 600; h += 40) {
      for (var n = 12; n <= 28; n++) {
        for (var open = 0; open < n; open++) {
          final fitted = layoutChainFitted(
            count: n,
            openIndex: open,
            width: width,
            height: h,
            unit: unit,
          );
          var reach = 0;
          for (final s in fitted.slots) {
            reach = s.x + s.width > reach ? s.x + s.width : reach;
            reach = -s.x > reach ? -s.x : reach;
          }
          expect(
            reach * unit * fitted.scale,
            closeTo(width / 2, 1e-6),
            reason: 'bords vides (n=$n, open=$open, h=$h)',
          );
          final halfH = chainHalfHeight(
            slots: fitted.slots,
            unit: unit * fitted.scale,
          );
          expect(2 * halfH <= h + 1e-6, isTrue);
        }
      }
    }
  });
}
