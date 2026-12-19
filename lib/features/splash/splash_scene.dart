import 'package:flutter/material.dart';

import '../../core/menu/menu_models.dart';
import '../../widgets/background_load_error.dart';

/// Taille de l'image de fond en pixels : repère de la scène de la table.
const double kSplashSceneWidth = 774;
const double kSplashSceneHeight = 1376;

/// Scène de la table à l'ouverture : fond fixe, sans animation.
class SplashTableScene extends StatelessWidget {
  const SplashTableScene({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: kSplashSceneWidth,
          height: kSplashSceneHeight,
          child: Image.asset(
            kSplashBackgroundAsset,
            fit: BoxFit.fill,
            errorBuilder: (_, error, __) => BackgroundLoadError(error: error),
          ),
        ),
      ),
    );
  }
}
