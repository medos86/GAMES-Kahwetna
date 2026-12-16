import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';
import 'package:flutter/services.dart';

import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';

/// Carte « Mon code d'ami » (issue #1736) : affiche le code, le copie et permet
/// de le régénérer. Le code est affiché en grand, en lettres espacées.
class FriendCodeCard extends StatelessWidget {
  const FriendCodeCard({
    super.key,
    required this.code,
    required this.onRegenerate,
  });

  final String code;
  final VoidCallback onRegenerate;

  @override
  Widget build(BuildContext context) {
    // Style BD (#1816) : case blanche, titre et code en Bangers, boutons BD.
    return ComicPanel(
      color: ComicPalette.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Mon code d'ami",
            style: TextStyle(
              fontFamily: 'Bangers',
              fontSize: 22,
              letterSpacing: 1,
              color: ComicPalette.ink,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            code,
            key: const Key('friend-code'),
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 34,
              letterSpacing: 4,
              color: ComicPalette.ink,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ComicButton(
                label: t('friendCopy'),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                },
              ),
              const SizedBox(width: 12),
              ComicButton(
                label: t('friendRegenerate'),
                variant: ComicButtonVariant.neutral,
                onPressed: onRegenerate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
