// Placement de la chaîne autour de la première pierre (#930).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_chain_layout.dart';

bool _overlap(ChainSlot a, ChainSlot b) =>
    a.x < b.x + b.width &&
    b.x < a.x + a.width &&
    a.y < b.y + b.height &&
    b.y < a.y + a.height;

bool _touch(ChainSlot a, ChainSlot b) {
  final shareX = a.x < b.x + b.width && b.x < a.x + a.width;
  final shareY = a.y < b.y + b.height && b.y < a.y + a.height;
  final side = (a.x + a.width == b.x || b.x + b.width == a.x) &&
      a.y < b.y + b.height &&
      b.y < a.y + a.height;
  final stacked = (a.y + a.height == b.y || b.y + b.height == a.y) && shareX;
  return (side || stacked) && !(shareX && shareY);
}

void main() {
  _rowGapTest();
  test('#930 : pas de chevauchement, chaque pierre touche la précédente', () {
    for (final halfWidth in [5, 7]) {
      for (var count = 1; count <= 40; count++) {
        for (var open = 0; open < count; open++) {
          final slots = layoutChainAroundCenter(
            count: count,
            openIndex: open,
            halfWidth: halfWidth,
          );
          expect(slots.length, count);
          for (var i = 0; i < count; i++) {
            for (var j = i + 1; j < count; j++) {
              expect(
                _overlap(slots[i], slots[j]),
                isFalse,
                reason: 'chevauchement $i/$j (n=$count, open=$open)',
              );
            }
            if (i + 1 < count) {
              expect(
                _touch(slots[i], slots[i + 1]),
                isTrue,
                reason: 'pierres $i et ${i + 1} non reliées',
              );
            }
          }
        }
      }
    }
  });

  test('#930 : la première pierre est au centre, horizontale', () {
    final slots = layoutChainAroundCenter(count: 5, openIndex: 2, halfWidth: 5);
    expect(slots[2].x, -1);
    expect(slots[2].y, 0);
    expect(slots[2].vertical, isFalse);
  });

  test('#1100 : virages H-V-H, rangée finit au bord', () {
    const e = 7;
    final slots = layoutChainAroundCenter(
      count: 60,
      openIndex: 0,
      halfWidth: e,
    );
    for (var i = 1; i + 1 < slots.length; i++) {
      final s = slots[i];
      if (!s.vertical) continue;
      expect(slots[i - 1].vertical, isFalse, reason: 'virage $i sans H avant');
      expect(slots[i + 1].vertical, isFalse, reason: 'virage $i sans H après');
    }
  });

  test('#1100 : le remplissage couvre toute la largeur du tapis', () {
    final slots = layoutChainAroundCenter(
      count: 60,
      openIndex: 0,
      halfWidth: 5,
    );
    expect(slots.any((s) => s.x + s.width == 5), isTrue);
    expect(slots.any((s) => s.x == -5), isTrue);
  });

  test('#930 : tout reste dans le tapis, symétrique en largeur', () {
    for (final halfWidth in [5, 7]) {
      final slots = layoutChainAroundCenter(
        count: 60,
        openIndex: 30,
        halfWidth: halfWidth,
      );
      for (final s in slots) {
        expect(s.x >= -halfWidth && s.x + s.width <= halfWidth, isTrue);
      }
    }
  });

  test('#930 : le bras droit descend, le bras gauche monte', () {
    final slots = layoutChainAroundCenter(
      count: 25,
      openIndex: 12,
      halfWidth: 5,
    );
    expect(slots.last.y > 0, isTrue);
    expect(slots.first.y < 0, isTrue);
  });

  test('#1064 : le remplissage de largeur fait toucher le bord du tapis', () {
    const width = 400.0;
    for (final edge in [4, 6, 8]) {
      final scale = fullWidthScale(edge: edge, width: width, unit: 20);
      expect(edge * 20 * scale, closeTo(width / 2, 1e-9));
    }
  });

  test('#1064 : la chaîne reste dans le tapis', () {
    final slots = layoutChainAroundCenter(
      count: 30,
      openIndex: 0,
      halfWidth: 5,
    );
    for (final s in slots) {
      expect(s.x >= -5 && s.x + s.width <= 5, isTrue);
    }
    expect(slots.any((s) => s.x + s.width == 5), isTrue);
  });

  test('#1064 : la chaîne touche toujours le bord du tapis', () {
    const width = 960.0;
    const unit = 95.0;
    final fitted = layoutChainFitted(
      count: 40,
      openIndex: 20,
      width: width,
      height: 3000,
      unit: unit,
    );
    var maxX = 0;
    for (final s in fitted.slots) {
      maxX = maxX > s.x + s.width ? maxX : s.x + s.width;
    }
    expect(maxX * unit * fitted.scale, closeTo(width / 2, 1e-6));
  });
}

// Entre deux rangées, il reste toujours une demi-pierre de distance : aucune rangée
// horizontale n'est collée à une autre rangée située juste au-dessus ou en dessous.
void _rowGapTest() {
  test('rangées séparées d\'une demi-pierre : pas de collage vertical', () {
    for (final halfWidth in [5, 7]) {
      for (var count = 2; count <= 40; count++) {
        for (var open = 0; open < count; open++) {
          final slots = layoutChainAroundCenter(
            count: count,
            openIndex: open,
            halfWidth: halfWidth,
          );
          final rows = slots.where((s) => !s.vertical).toList();
          for (final a in rows) {
            for (final b in rows) {
              if (identical(a, b) || (a.y - b.y).abs() != 1) continue;
              final sideBySide = a.x + a.width <= b.x || b.x + b.width <= a.x;
              expect(
                sideBySide,
                isTrue,
                reason: 'rangées collées (n=$count, open=$open)',
              );
            }
          }
        }
      }
    }
  });
}
