import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';

/// Demandes envoyées en attente, avec « Annuler » sur chaque ligne (annulation par l'expéditeur).
/// Rien ne s'affiche quand aucune demande n'est en attente.
class SentRequestsSection extends StatelessWidget {
  const SentRequestsSection({
    super.key,
    required this.sent,
    required this.onCancel,
  });

  /// Destinataires des demandes envoyées (voir sentRequestsTo).
  final Stream<List<String>> sent;

  /// Appelé avec l'identifiant du destinataire.
  final ValueChanged<String> onCancel;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: sent,
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <String>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t('sentRequestsTitle'),
                key: const Key('sent-requests-title'),
                style: const TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 20,
                  color: ComicPalette.ink,
                ),
              ),
              for (var i = 0; i < list.length; i++) ...[
                const SizedBox(height: 8),
                _SentRow(
                  // Clé par destinataire : une ligne retirée ne réutilise pas l'état d'une autre.
                  key: ValueKey('sent-row-${list[i]}'),
                  label: tf('sentRequestLabel', {'n': '${i + 1}'}),
                  onCancel: () => onCancel(list[i]),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SentRow extends StatelessWidget {
  const _SentRow({super.key, required this.label, required this.onCancel});

  final String label;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return ComicPanel(
      key: const Key('sent-request-row'),
      shadowOffset: const Offset(3, 3),
      radius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 20,
                letterSpacing: 0.8,
                color: ComicPalette.ink,
              ),
            ),
          ),
          ComicButton(
            key: const Key('sent-request-cancel'),
            label: t('friendCancelRequest'),
            variant: ComicButtonVariant.neutral,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}
