import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/game_style.dart';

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
    final style = GameStyle.current;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: style.outline, width: 4),
        boxShadow: [
          BoxShadow(color: style.outline, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Mon code d'ami",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SelectableText(
            code,
            key: const Key('friend-code'),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                },
                child: const Text('Copier'),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: onRegenerate,
                child: const Text('Régénérer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
