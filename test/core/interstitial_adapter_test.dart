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
}
