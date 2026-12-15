import 'package:flutter/material.dart';

import '../../core/theme/game_style.dart';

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
              'Aucune demande en attente.',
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
              label: 'Demande ${index + 1}',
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
    final style = GameStyle.current;
    return Container(
      key: const Key('request-row'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.outline, width: 3),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            key: const Key('request-decline'),
            onPressed: onDecline,
            child: const Text('Refuser'),
          ),
          ElevatedButton(
            key: const Key('request-accept'),
            onPressed: onAccept,
            child: const Text('Accepter'),
          ),
        ],
      ),
    );
  }
}
