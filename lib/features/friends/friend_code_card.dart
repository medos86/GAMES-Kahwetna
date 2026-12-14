import 'package:flutter/material.dart';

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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 4),
        boxShadow: const [
          BoxShadow(color: Colors.black, offset: Offset(0, 4)),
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
