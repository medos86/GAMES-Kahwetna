import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_table_layout.dart';

void main() {
  group('chkobbaTableZoom', () {
    test('peu de cartes = zoom avant, beaucoup = zoom arrière', () {
      expect(chkobbaTableZoom(0), 1.3);
      expect(chkobbaTableZoom(4), 1.3);
      expect(chkobbaTableZoom(16), 0.8);
      expect(chkobbaTableZoom(30), 0.8);
    });

    test('variation progressive entre les deux bornes', () {
      final zooms = [for (var n = 4; n <= 16; n++) chkobbaTableZoom(n)];
      for (var i = 1; i < zooms.length; i++) {
        expect(zooms[i] <= zooms[i - 1], isTrue);
      }
    });
  });

  group('chkobbaTableCardWidth', () {
    test('ne déborde jamais de la largeur disponible', () {
      final w = chkobbaTableCardWidth(
        baseWidth: 68,
        zoom: 1.3,
        columns: 4,
        maxWidth: 300,
      );
      expect(w * 4 + kChkobbaTableGap * 4 <= 300 + 0.001, isTrue);
    });

    test('garde la taille zoomée quand la place suffit', () {
      final w = chkobbaTableCardWidth(
        baseWidth: 68,
        zoom: 1.0,
        columns: 6,
        maxWidth: 1000,
      );
      expect(w, 68);
    });
  });
}
