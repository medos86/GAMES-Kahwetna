// Scène de la table à l'ouverture : fond fixe, sans animation.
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

  testWidgets('la scène affiche le fond sans aucune animation', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 800,
            child: SplashTableScene(),
          ),
        ),
      ),
    );
    // Aucune carte ni bulle : seulement le fond.
    expect(find.byType(Positioned), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });
}
