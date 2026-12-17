import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/ads_service.dart';

void main() {
  test('SDK initialisé une seule fois', () async {
    var calls = 0;
    final service = AdsService(
      initializer: () async {
        calls++;
      },
    );

    expect(service.isInitialized, isFalse);
    await service.initialize();
    await service.initialize();

    expect(calls, 1);
    expect(service.isInitialized, isTrue);
  });

  test('les bannières utilisent les blocs AdMob Android et iOS', () {
    expect(AdUnitIds.useTestIds, isTrue);
    expect(
      AdUnitIds.banner(TargetPlatform.android),
      'ca-app-pub-8112474614416750/6675438455',
    );
    expect(
      AdUnitIds.banner(TargetPlatform.iOS),
      'ca-app-pub-8112474614416750/3182916007',
    );
  });

  test('les vidéos récompensées utilisent les blocs configurés dans AdMob', () {
    expect(
      AdUnitIds.rewarded(TargetPlatform.android),
      'ca-app-pub-8112474614416750/5031184295',
    );
    expect(
      AdUnitIds.rewarded(TargetPlatform.iOS),
      'ca-app-pub-8112474614416750/6451756376',
    );
  });

  test('les interstitiels utilisent les blocs AdMob Android et iOS', () {
    expect(
      AdUnitIds.interstitial(TargetPlatform.android),
      'ca-app-pub-8112474614416750/1346080991',
    );
    expect(
      AdUnitIds.interstitial(TargetPlatform.iOS),
      'ca-app-pub-8112474614416750/5532738014',
    );
  });
}
