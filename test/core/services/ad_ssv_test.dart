import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/ad_ssv.dart';

void main() {
  test('sans identifiant : aucune option', () {
    expect(ssvOptionsFor(null), isNull);
    expect(ssvOptionsFor(''), isNull);
  });

  test('les options SSV transportent le joueur et le type de récompense', () {
    final options = ssvOptionsFor(
      'alice-uid',
      customData: 'ad_free',
    );
    expect(options?.userId, 'alice-uid');
    expect(options?.customData, 'ad_free');
  });
}
