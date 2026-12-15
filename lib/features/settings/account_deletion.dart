import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';

/// Efface le compte : données et compte Firebase, côté serveur (issue #1743).
typedef AccountDeleter = Future<void> Function();

/// Appelle la fonction serveur « deleteAccount », puis déconnecte le joueur.
Future<void> deleteMyAccount() async {
  final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
  await functions.httpsCallable('deleteAccount').call<Map<String, dynamic>>();
  await FirebaseAuth.instance.signOut();
}

/// Demande confirmation, supprime le compte, puis revient à l'accueil.
/// Renvoie true si le compte a été supprimé.
Future<bool> confirmAndDeleteAccount(
  BuildContext context, {
  AccountDeleter deleter = deleteMyAccount,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const _ConfirmDialog(),
  );
  if (confirmed != true || !context.mounted) return false;

  try {
    await deleter();
  } catch (_) {
    if (!context.mounted) return false;
    await _showMessage(
      context,
      'Suppression impossible pour le moment. Réessaie.',
    );
    return false;
  }
  if (!context.mounted) return true;
  await _showMessage(context, 'Ton compte est supprimé.');
  if (context.mounted) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
  return true;
}

Future<void> _showMessage(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    builder: (_) => _MessageDialog(message: message),
  );
}

/// Panneau BD : fond vert, contour noir 4 px.
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ComicPalette.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ComicPalette.panelGreen,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: ComicPalette.ink, width: 4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog();

  @override
  Widget build(BuildContext context) {
    return _Panel(
      children: [
        const Text(
          'Supprimer mon compte ?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ComicPalette.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Tes amis, tes invitations et tes données de jeu seront effacés. '
          'Cette action est définitive.',
          textAlign: TextAlign.center,
          style: TextStyle(color: ComicPalette.white),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          key: const Key('confirm-delete'),
          style: ElevatedButton.styleFrom(
            backgroundColor: ComicPalette.dangerRed,
            foregroundColor: ComicPalette.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Supprimer définitivement'),
        ),
        TextButton(
          key: const Key('cancel-delete'),
          style: TextButton.styleFrom(foregroundColor: ComicPalette.white),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}

class _MessageDialog extends StatelessWidget {
  const _MessageDialog({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: ComicPalette.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          key: const Key('account-ok'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
