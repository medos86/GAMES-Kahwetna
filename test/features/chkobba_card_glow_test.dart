import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';

void main() {
  const gold = Color(0xFFFACC15);

  test('carte non sélectionnée et sans bordure : aucune ombre', () {
    expect(chkobbaCardShadows(borderless: true), isNull);
  });

  test('carte sélectionnée sans bordure : halo lumineux doré', () {
    final shadows = chkobbaCardShadows(borderless: true, ring: gold)!;
    expect(shadows.length, greaterThanOrEqualTo(2));
    // Le halo est diffus (flou > 0) et sans décalage : il entoure la carte.
    for (final s in shadows) {
      expect(s.blurRadius, greaterThan(0));
      expect(s.offset, Offset.zero);
      expect(s.color.toARGB32() & 0x00FFFFFF, gold.toARGB32() & 0x00FFFFFF);
    }
    // Le halo externe est plus large que le cœur.
    expect(shadows.last.blurRadius, greaterThan(shadows.first.blurRadius));
  });

  test('carte sélectionnée avec contour BD : halo puis ombre noire', () {
    final shadows = chkobbaCardShadows(borderless: false, ring: gold)!;
    expect(shadows.last.color, const Color(0xFF000000));
    expect(shadows.last.offset, const Offset(0, 4));
    expect(shadows.length, 3);
  });

  test('carte sans sélection avec contour BD : ombre dure seule', () {
    final shadows = chkobbaCardShadows(borderless: false)!;
    expect(shadows.length, 1);
    expect(shadows.single.blurRadius, 0);
  });
}
