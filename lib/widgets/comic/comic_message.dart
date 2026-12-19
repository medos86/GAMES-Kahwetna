import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';
import '../comic_button.dart';
import 'comic_panel.dart';

/// Message centré en style BD (remplace le SnackBar et le menu du bas).
/// Le bouton « OK » ferme la fenêtre.
Future<void> showComicMessage(BuildContext context, String text) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: ComicPalette.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ComicPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: ComicPalette.ink,
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: ComicButton(
                label: 'OK',
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
