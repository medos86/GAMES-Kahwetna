import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';

void main() {
  group('showcaseFor', () {
    test('aucune prise spéciale : pas de célébration', () {
      expect(showcaseFor(), isNull);
    });

    test('Chkobba : célébration Chkobba', () {
      expect(showcaseFor(chkobba: true), ChkobbaShowcase.chkobba);
    });

    test('7 de carreau : célébration 7', () {
      expect(showcaseFor(haya: true), ChkobbaShowcase.seven);
    });

    test('Chkobba sur le 7 de carreau : la Chkobba prime', () {
      expect(showcaseFor(chkobba: true, haya: true), ChkobbaShowcase.chkobba);
    });
  });
}
