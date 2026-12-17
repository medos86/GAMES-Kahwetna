import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../multiplayer/firebase_anonymous.dart';
import 'ad_request_policy.dart';
import 'ad_ssv.dart';
import 'ads_service.dart';

enum RewardedVideoPurpose {
  walletCoins('wallet_coins'),
  adFree('ad_free');

  const RewardedVideoPurpose(this.ssvCustomData);

  final String ssvCustomData;
}

/// Source d'une vidéo récompensée (issue #470).
///
/// Séparée du SDK pour que la logique de récompense soit testable sans AdMob.
abstract interface class RewardedAdAdapter {
  /// `true` quand une vidéo est prête à être montrée.
  bool get loaded;

  /// Charge la prochaine vidéo. Une erreur laisse [loaded] à `false`.
  Future<void> load();

  /// Montre la vidéo. Renvoie `true` seulement si le joueur l'a regardée jusqu'au bout.
  Future<bool> show({required String customData});
}

/// Vidéo récompensée réelle via `google_mobile_ads`.
class GoogleRewardedAdAdapter implements RewardedAdAdapter {
  GoogleRewardedAdAdapter({
    Future<String?> Function()? userId,
    Future<void> Function()? ready,
  })  : _userId = userId ?? firebaseAnonymousSignIn,
        _ready = ready ?? (() => AdsService.instance.initialize());

  /// Identifiant du joueur, transmis au serveur avec la récompense (#1907).
  final Future<String?> Function() _userId;

  // Attend la fin de l'initialisation du SDK avant de demander une vidéo (#1958).
  final Future<void> Function() _ready;

  RewardedAd? _ad;
  String? _loadedUserId;

  @override
  bool get loaded => _ad != null;

  @override
  Future<void> load() async {
    _loadedUserId = null;
    try {
      await _ready();
      final uid = await _userId();
      await RewardedAd.load(
        adUnitId: AdUnitIds.rewarded(defaultTargetPlatform),
        request: currentAdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _ad = ad;
            _loadedUserId = uid;
          },
          onAdFailedToLoad: (error) {
            debugPrint(
              '[ads] vidéo récompensée : échec de chargement ${error.message}',
            );
            _ad = null;
            _loadedUserId = null;
          },
        ),
      );
    } catch (_) {
      // La vidéo est optionnelle : une erreur ne doit jamais bloquer le jeu.
      _ad = null;
      _loadedUserId = null;
    }
  }

  @override
  Future<bool> show({required String customData}) async {
    final ad = _ad;
    if (ad == null) return false;
    _ad = null;
    final uid = _loadedUserId;
    _loadedUserId = null;

    final options = ssvOptionsFor(uid, customData: customData);
    if (options != null) {
      try {
        await ad.setServerSideOptions(options);
      } catch (error, stackTrace) {
        ad.dispose();
        unawaited(load());
        Error.throwWithStackTrace(error, stackTrace);
      }
    }

    final done = Completer<bool>();
    var earned = false;

    void finish(bool value) {
      if (!done.isCompleted) done.complete(value);
      load(); // Prépare la vidéo suivante.
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        finish(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        finish(false);
      },
    );
    ad.show(onUserEarnedReward: (_, __) => earned = true);
    return done.future;
  }
}

/// Décide si une vidéo récompensée est proposée et accorde la récompense (issue #470).
///
/// Règles : pas de bouton si aucune vidéo n'est prête ; la récompense n'est accordée
/// qu'après visionnage complet.
class RewardedVideoService {
  RewardedVideoService({RewardedAdAdapter? adapter})
      : _adapter = adapter ?? GoogleRewardedAdAdapter();

  /// Instance partagée par l'application.
  static final RewardedVideoService instance = RewardedVideoService();

  final RewardedAdAdapter _adapter;

  /// `true` quand le bouton « regarder une vidéo » peut être affiché.
  final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  /// `true` si une vidéo est prête maintenant.
  bool get isReady => _adapter.loaded;

  /// Charge une vidéo à l'avance (à appeler au démarrage des écrans concernés).
  Future<void> preload() async {
    await _adapter.load();
    ready.value = _adapter.loaded;
  }

  /// Propose la vidéo au joueur. Renvoie `true` uniquement si la récompense est acquise.
  Future<bool> watch({
    RewardedVideoPurpose purpose = RewardedVideoPurpose.walletCoins,
  }) async {
    // Issue #504 : si la vidéo n'est pas prête, on tente un rechargement avant d'abandonner.
    if (!isReady) await preload();
    if (!isReady) return false;
    final earned = await _adapter.show(customData: purpose.ssvCustomData);
    ready.value = _adapter.loaded;
    return earned;
  }
}
