import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';

/// La bannière pub d'une partie Chkobba en ligne suit la même règle qu'en solo.
void main() {
  test('la pub s\'affiche tant que la version sans pub n\'est pas active', () {
    expect(chkobbaShowsAd(adFree: false), isTrue);
  });

  test('la pub est masquée quand la version sans pub est active', () {
    expect(chkobbaShowsAd(adFree: true), isFalse);
  });
}
