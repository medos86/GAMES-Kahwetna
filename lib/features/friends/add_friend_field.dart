import 'package:flutter/material.dart';

import '../../core/multiplayer/friend_request_service.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic_button.dart';

/// Message affiché après un envoi de demande par code (issue #1775).
String addFriendMessage(SendOutcome outcome) {
  switch (outcome) {
    case SendOutcome.sent:
      return 'Demande envoyée !';
    case SendOutcome.invalidCode:
      return 'Code invalide';
    case SendOutcome.unknownCode:
      return 'Aucun joueur avec ce code';
    case SendOutcome.self:
      return 'C\'est ton propre code';
    case SendOutcome.alreadyFriends:
      return 'Vous êtes déjà amis';
    case SendOutcome.full:
      return 'Ta liste d\'amis est pleine';
    case SendOutcome.refused:
      return 'Demande impossible pour le moment';
  }
}

/// Champ « Code d'ami » et bouton « Envoyer la demande ».
class AddFriendField extends StatefulWidget {
  const AddFriendField({super.key, required this.onSubmit});

  /// Envoie la demande pour ce code et renvoie le résultat.
  final Future<SendOutcome> Function(String code) onSubmit;

  @override
  State<AddFriendField> createState() => _AddFriendFieldState();
}

class _AddFriendFieldState extends State<AddFriendField> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final code = _controller.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() => _busy = true);
    final outcome = await widget.onSubmit(code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (outcome == SendOutcome.sent) _controller.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(addFriendMessage(outcome))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('add-friend-code'),
              controller: _controller,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Code d\'ami',
                isDense: true,
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          // Style BD (#1816) : bouton jaune à contour d'encre.
          ComicButton(
            key: const Key('add-friend-send'),
            onPressed: _busy ? null : _send,
            label: 'Envoyer la demande',
          ),
        ],
      ),
    );
  }
}
