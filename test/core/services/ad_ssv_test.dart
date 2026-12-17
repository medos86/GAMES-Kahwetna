import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/ad_ssv.dart';

void main() {
  test('sans identifiant : aucune option', () {
    expect(ssvOptionsFor(null), isNull);
    expect(ssvOptionsFor(''), isNull);
  });

  test('avec un identifiant : options produites pour la pub', () {
    expect(ssvOptionsFor('alice-uid'), isNotNull);
  });
}
