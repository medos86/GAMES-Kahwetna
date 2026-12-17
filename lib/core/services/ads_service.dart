import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_consent.dart';
import 'consent_sync.dart';

/// Identifiants d'unités publicitaires (issue #465).
///
/// Les formats utilisent les blocs AdMob configurés lorsqu'ils sont disponibles.
/// Les formats sans identifiant fourni restent en test.
class AdUnitIds {
  const AdUnitIds._();

  /// Les formats sans identifiant de production configuré restent en test.
  static const bool useTestIds = true;
  static const bool useProductionBannerAndroid = true;
  static const bool useProductionBannerIos = true;
  static const bool useProductionInterstitialAndroid = true;
  static const bool useProductionInterstitialIos = true;
  static const bool useProductionRewardedAndroid = true;
  static const bool useProductionRewardedIos = true;

  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _productionBannerAndroid =
      'ca-app-pub-8112474614416750/6675438455';
  static const String _productionBannerIos =
      'ca-app-pub-8112474614416750/3182916007';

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
    if (platform == TargetPlatform.android && useProductionBannerAndroid) {
      return _productionBannerAndroid;
    }
    if (platform == TargetPlatform.iOS && useProductionBannerIos) {
      return _productionBannerIos;
    }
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
  static const String _productionInterstitialAndroid =
      'ca-app-pub-8112474614416750/1346080991';
  static const String _productionInterstitialIos =
      'ca-app-pub-8112474614416750/5532738014';

  /// Identifiant d'interstitiel entre deux parties (issue #471).
  static String interstitial(TargetPlatform platform) {
    if (platform == TargetPlatform.android &&
        useProductionInterstitialAndroid) {
      return _productionInterstitialAndroid;
    }
    if (platform == TargetPlatform.iOS && useProductionInterstitialIos) {
      return _productionInterstitialIos;
    }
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

  /// Attente d'initialisation utilisée par les formats de pub (#1958).
  /// Remplaçable dans les tests (`test/flutter_test_config.dart`) pour ne pas démarrer le SDK.
  @visibleForTesting
  static Future<void> Function() waitUntilReady = () => instance.initialize();

  final Future<void> Function() _initializer;
  Future<void>? _initialization;

  /// Délai maximum d'attente du consentement (UMP puis ATT) (#1958).
  /// Au-delà, le SDK démarre quand même : les pubs sont non personnalisées.
  static const Duration consentTimeout = Duration(seconds: 30);

  static Future<void> _defaultInitializer() async {
    // Consentement (UMP puis ATT) avant le SDK : les pubs ne sont demandées qu'après (#466).
    try {
      await syncConsent(
        consent: ConsentService.instance,
        ump: const GoogleUmpGateway(),
        tracking: PlatformTrackingAuthorizer(),
      ).timeout(consentTimeout);
    } on TimeoutException {
      // Un callback UMP ou ATT jamais revenu ne doit pas bloquer les pubs pour toujours (#1958).
      debugPrint(
        '[ads] consentement non obtenu à temps : pubs non personnalisées',
      );
    }
    await MobileAds.instance.initialize();
  }

  /// `true` une fois le SDK initialisé avec succès.
  bool get isInitialized => _initialization != null;

  /// Appels suivants : aucune réinitialisation.
  Future<void> initialize() {
    return _initialization ??= _initializer();
  }
}
