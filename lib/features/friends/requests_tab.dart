import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';

import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';

/// Onglet « Demandes » de l'écran Amis (issue #1741) : demandes reçues en
/// direct, avec Accepter et Refuser sur chaque ligne.
class RequestsTab extends StatelessWidget {
  const RequestsTab({
    super.key,
    required this.incoming,
    required this.onAccept,
    required this.onDecline,
  });

  /// Flux des expéditeurs des demandes reçues (voir FriendGraph.incomingFrom).
  final Stream<List<String>> incoming;

  /// Appelé avec l'identifiant de l'expéditeur.
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onDecline;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: incoming,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(key: Key('requests-loading')),
          );
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return const Center(
            key: Key('requests-empty'),
            child: Text(
              t('requestsEmpty'),
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final uid = list[index];
            return _RequestRow(
              label: tf('requestLabel', {'n': '${index + 1}'}),
              onAccept: () => onAccept(uid),
              onDecline: () => onDecline(uid),
            );
          },
        );
      },
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({
    required this.label,
    required this.onAccept,
    required this.onDecline,
  });

  final String label;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    // Style BD (#1816) : case de papier, boutons BD.
    return ComicPanel(
      key: const Key('request-row'),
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
            key: const Key('request-decline'),
            label: t('friendDecline'),
            variant: ComicButtonVariant.neutral,
            onPressed: onDecline,
          ),
          const SizedBox(width: 8),
          ComicButton(
            key: const Key('request-accept'),
            label: t('friendAccept'),
            onPressed: onAccept,
          ),
        ],
      ),
    );
  }
}
