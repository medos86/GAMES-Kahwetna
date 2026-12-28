import 'package:material_ui/material_ui.dart';

import '../core/i18n/app_language.dart';
import '../core/theme/comic_palette.dart';
import 'comic/comic_panel.dart';
import 'comic_button.dart';

/// Annonce qu'une partie en ligne s'est finie par forfait.
/// [won] : vrai si l'adversaire est parti, faux si c'est ce joueur.
Future<void> showForfeitDialog(BuildContext context, {required bool won}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      key: const ValueKey('forfeit-dialog'),
      backgroundColor: ComicPalette.paper.withAlpha(0),
      insetPadding: const EdgeInsets.all(24),
      child: ComicPanel(
        color: ComicPalette.paper,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t(won ? 'forfeitWon' : 'forfeitLost'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 24,
                color: ComicPalette.ink,
              ),
            ),
            const SizedBox(height: 16),
            ComicButton(
              label: 'OK',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
