import 'package:flutter/material.dart';

/// Fond affiché quand une image de fond ne se charge pas (#1998).
/// Partagé par l'écran de démarrage et le menu principal.
class BackgroundLoadError extends StatelessWidget {
  const BackgroundLoadError({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF2BB8EA),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          // Diagnostic temporaire : affiche la raison exacte si l'image ne se charge pas.
          child: Text(
            'Fond introuvable : $error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
