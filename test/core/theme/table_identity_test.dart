// Tapis margoum de la Chkobba (#2330).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/core/theme/table_identity.dart';

void main() {
  test('#2330 : la Chkobba a son propre tapis et son médaillon', () {
    expect(
      TableIdentity.chkobba,
      const MargoumDecoration(MargoumPart.field),
    );
    expect(TableIdentity.chkobba, isNot(TableIdentity.chkobbaCentre));
    expect(
      TableIdentity.chkobbaCentre.hashCode,
      const MargoumDecoration(MargoumPart.medallion).hashCode,
    );
  });

  test('#2330 : grenat lisible sous le texte papier (WCAG 4,5)', () {
    for (final c in [MargoumPalette.centre, MargoumPalette.edge]) {
      expect(c.r, greaterThan(c.b));
      expect(contrastRatio(ComicPalette.paper, c), greaterThan(4.5));
    }
  });

  testWidgets('#2330 : le fond et le médaillon se dessinent', (tester) async {
    for (final part in MargoumPart.values) {
      await tester.pumpWidget(
        Center(
          child: SizedBox(
            width: 300,
            height: 400,
            child: DecoratedBox(decoration: MargoumDecoration(part)),
          ),
        ),
      );
      expect(find.byType(DecoratedBox), paints..path());
      expect(tester.takeException(), isNull);
    }
  });
}
