import 'package:flutter/material.dart';

import '../../../widgets/comic_button.dart';
import 'online_play_screen.dart';

/// Bouton « Jouer en ligne », affiché dans le menu Chkobba (issue #1418, style BD #1636).
///
/// Le bouton n'est pas dans le menu principal : il n'apparaît que sur l'écran de choix
/// de la Chkobba. [openScreen] est injectable pour les tests.
class OnlinePlayButton extends StatelessWidget {
  const OnlinePlayButton({super.key, this.openScreen});

  final WidgetBuilder? openScreen;

  @override
  Widget build(BuildContext context) {
    return ComicButton(
      key: const Key('online-play-button'),
      label: 'Jouer en ligne',
      icon: Icons.wifi,
      variant: ComicButtonVariant.neutral,
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: openScreen ?? (_) => const OnlinePlayScreen(),
        ),
      ),
    );
  }
}
