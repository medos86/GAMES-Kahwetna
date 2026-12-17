import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_consent.dart';
import 'consent_sync.dart';

/// Identifiants d'unités publicitaires (issue #465).
///
/// Les bannières et interstitiels utilisent des identifiants de test.
/// Les vidéos récompensées utilisent les blocs de production configurés dans AdMob.
class AdUnitIds {
  const AdUnitIds._();

  /// Les bannières et interstitiels restent en test.
  static const bool useTestIds = true;
  static const bool useProductionRewardedAndroid = true;
  static const bool useProductionRewardedIos = true;

  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';

  static const String _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedIos =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _productionRewardedAndroid =
      'ca-app-pub-8112474614416750/5031184295';
  static const String _productionRewardedIos =
      'ca-app-pub-8112474614416750/6451756376';

  /// Identifiant de bannière pour la plateforme donnée.
  static String banner(TargetPlatform platform) {
    if (!useTestIds) {
      throw StateError(
        'Identifiants de production non configurés (voir #466).',
      );
    }
    return platform == TargetPlatform.iOS ? _testBannerIos : _testBannerAndroid;
  }

  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';

  /// Identifiant d'interstitiel entre deux parties (issue #471).
  static String interstitial(TargetPlatform platform) {
    if (!useTestIds) {
      throw StateError(
        'Identifiants de production non configurés (voir #466).',
      );
    }
    return platform == TargetPlatform.iOS
        ? _testInterstitialIos
        : _testInterstitialAndroid;
  }

  /// Identifiant de vidéo récompensée pour la plateforme donnée (issue #470).
  static String rewarded(TargetPlatform platform) {
    if (platform == TargetPlatform.android && useProductionRewardedAndroid) {
      return _productionRewardedAndroid;
    }
    if (platform == TargetPlatform.iOS && useProductionRewardedIos) {
      return _productionRewardedIos;
    }
    if (!useTestIds) {
      throw StateError(
        'Identifiants de production non configurés (voir #466).',
      );
    }
    return platform == TargetPlatform.iOS
        ? _testRewardedIos
        : _testRewardedAndroid;
  }
}

/// Initialise le SDK publicitaire une seule fois (issue #465).
class AdsService {
  AdsService({Future<void> Function()? initializer})
      : _initializer = initializer ?? _defaultInitializer;

  /// Instance partagée par l'application.
  static final AdsService instance = AdsService();

  final Future<void> Function() _initializer;
  Future<void>? _initialization;

  static Future<void> _defaultInitializer() async {
    // Consentement (UMP puis ATT) avant le SDK : les pubs ne sont demandées qu'après (#466).
    await syncConsent(
      consent: ConsentService.instance,
      ump: const GoogleUmpGateway(),
      tracking: PlatformTrackingAuthorizer(),
    );
    await MobileAds.instance.initialize();
  }

  /// `true` une fois le SDK initialisé avec succès.
  bool get isInitialized => _initialization != null;

  /// Appels suivants : aucune réinitialisation.
  Future<void> initialize() {
    return _initialization ??= _initializer();
  }
}
