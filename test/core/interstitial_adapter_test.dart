import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:kahwetne/core/services/interstitial_service.dart';

void main() {
  // Régression #1308 : le Future du SDK se termine dès l'envoi de la requête,
  // avant que la pub soit chargée. load() doit attendre le callback.
  test('load() attend le callback de chargement (#1308)', () async {
    InterstitialAdLoadCallback? captured;
    final adapter = GoogleInterstitialAdAdapter(
      adUnitId: () => 'test-unit',
      request: () => AdRequest(),
      ready: () async {},
      loader: ({
        required String adUnitId,
        required AdRequest request,
        required InterstitialAdLoadCallback adLoadCallback,
      }) {
        // Simule le SDK : le Future se termine tout de suite, sans pub chargée.
        captured = adLoadCallback;
        return Future<void>.value();
      },
    );

    var finished = false;
    // Le callback n'est jamais appelé : load() reste en attente, volontairement.
    unawaited(adapter.load().then((_) => finished = true));

    await Future<void>.delayed(Duration.zero);
    expect(
      finished,
      isFalse,
      reason: 'load() ne doit pas finir avant le callback',
    );
    expect(captured, isNotNull);
    expect(adapter.loaded, isFalse);
  });

  test('une erreur du SDK ne bloque jamais le jeu (#1308)', () async {
    final adapter = GoogleInterstitialAdAdapter(
      adUnitId: () => 'test-unit',
      request: () => AdRequest(),
      ready: () async {},
      loader: ({
        required String adUnitId,
        required AdRequest request,
        required InterstitialAdLoadCallback adLoadCallback,
      }) {
        return Future<void>.error(StateError('réseau'));
      },
    );

    await adapter.load();
    expect(adapter.loaded, isFalse);
  });

  // Régression #1958 : aucune demande de pub avant la fin de l'initialisation du SDK.
  test('load() attend la fin de l\'initialisation du SDK (#1958)', () async {
    final ready = Completer<void>();
    var loaderCalls = 0;
    final adapter = GoogleInterstitialAdAdapter(
      adUnitId: () => 'test-unit',
      request: () => AdRequest(),
      ready: () => ready.future,
      loader: ({
        required String adUnitId,
        required AdRequest request,
        required InterstitialAdLoadCallback adLoadCallback,
      }) {
        loaderCalls++;
        return Future<void>.value();
      },
    );

    unawaited(adapter.load());
    await Future<void>.delayed(Duration.zero);
    expect(
      loaderCalls,
      0,
      reason: 'pas de demande tant que le SDK n\'est pas prêt',
    );

    ready.complete();
    await Future<void>.delayed(Duration.zero);
    expect(loaderCalls, 1);
  });
}
