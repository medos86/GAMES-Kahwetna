import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/rewarded_video_service.dart';

/// Faux adaptateur qui compte les chargements (issue #1948).
class CountingRewardedAd implements RewardedAdAdapter {
  bool ready = false;
  int loads = 0;

  @override
  bool get loaded => ready;

  @override
  Future<void> load() async {
    loads++;
    ready = true;
  }

  @override
  Future<bool> show({required String customData}) async {
    ready = false;
    return true;
  }
}

void main() {
  test('preload charge la vidéo à l\'avance (#1948)', () async {
    final ad = CountingRewardedAd();
    final service = RewardedVideoService(adapter: ad);

    await service.preload();

    expect(service.isReady, isTrue);
    expect(service.ready.value, isTrue);
    expect(ad.loads, 1);
  });

  test('watch n\'recharge pas si la vidéo est déjà préchargée (#1948)', () async {
    final ad = CountingRewardedAd();
    final service = RewardedVideoService(adapter: ad);

    await service.preload();
    expect(await service.watch(), isTrue);
    expect(ad.loads, 1);
  });

  test('Info.plist déclare SKAdNetworkItems pour iOS (#1948)', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<key>SKAdNetworkItems</key>'));
    expect(plist, contains('cstr6suwn9.skadnetwork'));
  });
}
