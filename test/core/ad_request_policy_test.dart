import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/ad_audience.dart';
import 'package:kahwetne/core/services/ad_consent.dart';
import 'package:kahwetne/core/services/ad_request_policy.dart';

void main() {
  const thirteenPlus = AdAudienceRules(audience: AdAudience.thirteenPlus);

  test('réglage actuel : toujours non personnalisée, même avec accord', () {
    for (final consent in AdConsentState.values) {
      expect(adRequestFor(consent: consent).nonPersonalizedAds, isTrue);
    }
    expect(currentAdRequest().nonPersonalizedAds, isTrue);
  });

  test('public 13+ : personnalisée seulement avec accord', () {
    for (final consent in AdConsentState.values) {
      expect(
        adRequestFor(consent: consent, rules: thirteenPlus).nonPersonalizedAds,
        consent != AdConsentState.granted,
        reason: 'consentement $consent',
      );
    }
  });
}
