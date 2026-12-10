import 'package:flutter/material.dart';

import 'online_play_screen.dart';

/// Bouton « Jouer en ligne », affiché dans le menu Chkobba (issue #1418).
///
/// Le bouton n'est pas dans le menu principal : il n'apparaît que sur l'écran de choix
/// de la Chkobba. [openScreen] est injectable pour les tests.
class OnlinePlayButton extends StatelessWidget {
  const OnlinePlayButton({super.key, this.openScreen});

  final WidgetBuilder? openScreen;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      key: const Key('online-play-button'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0x8C081735),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      ),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: openScreen ?? (_) => const OnlinePlayScreen(),
        ),
      ),
      icon: const Icon(Icons.wifi),
      label: const Text(
        'Jouer en ligne',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}
