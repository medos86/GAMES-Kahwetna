import 'package:flutter/material.dart';

import 'online_phase.dart';

/// Écran de la Chkobba en ligne : attente, tour du joueur, fin de partie (issue #1348).
class OnlineChkobbaView extends StatelessWidget {
  const OnlineChkobbaView({
    super.key,
    required this.roomCode,
    required this.phase,
    this.iWon,
  });

  final String roomCode;
  final OnlinePhase phase;

  /// Renseigné seulement en fin de partie : vrai si ce joueur a gagné.
  final bool? iWon;

  String get _message {
    switch (phase) {
      case OnlinePhase.connecting:
        return 'Connexion à la partie…';
      case OnlinePhase.waitingOpponent:
        return 'En attente de l\'adversaire…';
      case OnlinePhase.yourTurn:
        return 'À vous de jouer';
      case OnlinePhase.opponentTurn:
        return 'Tour de l\'adversaire';
      case OnlinePhase.finished:
        if (iWon == true) return 'Vous avez gagné !';
        if (iWon == false) return 'Vous avez perdu';
        return 'Partie terminée';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showCode = phase == OnlinePhase.waitingOpponent;
    return Scaffold(
      appBar: AppBar(title: const Text('Chkobba en ligne')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _message,
              key: const Key('online-message'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (showCode) ...[
              const SizedBox(height: 16),
              const Text('Code de la salle'),
              SelectableText(
                roomCode,
                key: const Key('online-room-code'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
