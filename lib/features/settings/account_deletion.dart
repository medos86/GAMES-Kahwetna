import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';

import '../../core/services/profile_store.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';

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
      t('deleteFailed'),
    );
    return false;
  }
  await clearProfile();
  if (!context.mounted) return true;
  await _showMessage(context, t('deleteDone'));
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

/// Panneau BD : papier, contour encre, ombre décalée (comme les autres dialogues).
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ComicPalette.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ComicPanel(
        color: ComicPalette.paper,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// Titre BD (Bangers), comme les autres dialogues de l'app.
class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Bangers',
        fontSize: 28,
        color: ComicPalette.ink,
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
        _Title(t('deleteTitle')),
        const SizedBox(height: 8),
        Text(
          t('deleteBody'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: ComicPalette.ink),
        ),
        const SizedBox(height: 16),
        ComicButton(
          key: const Key('cancel-delete'),
          label: t('deleteCancel'),
          variant: ComicButtonVariant.neutral,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        const SizedBox(height: 8),
        ComicButton(
          key: const Key('confirm-delete'),
          label: t('deleteConfirm'),
          variant: ComicButtonVariant.danger,
          onPressed: () => Navigator.of(context).pop(true),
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
        _Title(message),
        const SizedBox(height: 16),
        ComicButton(
          key: const Key('account-ok'),
          label: 'OK',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
