// Scène de la table à l'ouverture : cartes distribuées et réactions (#1389).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/features/splash/splash_scene.dart';

void main() {
  test('le repère de la scène correspond à la taille de l\'image de fond', () {
    final b = File(kSplashBackgroundAsset).readAsBytesSync();
    final w = (b[26] | (b[27] << 8)) & 0x3fff;
    final h = (b[28] | (b[29] << 8)) & 0x3fff;
    expect(kSplashSceneWidth, w.toDouble());
    expect(kSplashSceneHeight, h.toDouble());
  });

  test('une fenêtre d\'animation est nulle hors de son intervalle', () {
    expect(splashPulse(0.1, 0.25, 0.55), 0);
    expect(splashPulse(0.99, 0.25, 0.55), 0);
  });

  test('une fenêtre d\'animation atteint 1 et redescend', () {
    expect(splashPulse(0.4, 0.25, 0.55), 1);
    expect(splashPulse(0.54, 0.25, 0.55), lessThan(1));
    expect(splashPulse(0.3, 0.25, 0.55), lessThan(1));
  });

  test('la carte part de la pile et arrive à la main', () {
    expect(splashCardPosition(0), kTablePileCenter);
    expect(splashCardPosition(0.35), kDealTarget);
    expect(splashCardPosition(0.9), kDealTarget);
  });

  testWidgets('la scène affiche la carte et les deux bulles', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 800,
            child: SplashTableScene(zoom: AlwaysStoppedAnimation(0)),
          ),
        ),
      ),
    );
    // Une carte et deux bulles de réaction.
    expect(find.byType(Positioned), findsNWidgets(3));

    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(Positioned), findsNWidgets(3));

    await tester.pumpWidget(const SizedBox());
  });
}
