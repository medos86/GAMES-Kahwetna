import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';

import '../../core/multiplayer/friend_request_service.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic_button.dart';

/// Message affiché après un envoi de demande par code (issue #1775).
String addFriendMessage(SendOutcome outcome) {
  switch (outcome) {
    case SendOutcome.sent:
      return t('friendSendOk');
    case SendOutcome.invalidCode:
      return t('friendCodeInvalid');
    case SendOutcome.unknownCode:
      return t('friendCodeUnknown');
    case SendOutcome.self:
      return t('friendCodeSelf');
    case SendOutcome.alreadyFriends:
      return t('friendAlready');
    case SendOutcome.full:
      return t('friendListFull');
    case SendOutcome.refused:
      return t('friendRefused');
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
    // Le code est vidé à chaque envoi terminé (issue #1840).
    setState(() {
      _busy = false;
      _controller.clear();
    });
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
                labelText: t('friendCodeLabel'),
                // Police BD (Bangers) comme les autres textes (#1840).
                labelStyle: TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 18,
                  letterSpacing: 0.8,
                  color: ComicPalette.ink,
                ),
                floatingLabelStyle: TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 18,
                  letterSpacing: 0.8,
                  color: ComicPalette.ink,
                ),
                isDense: true,
              ),
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 20,
                letterSpacing: 2,
                color: ComicPalette.ink,
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          // Style BD (#1816) : bouton jaune à contour d'encre. Pendant l'envoi,
          // le libellé change pour montrer que la demande part (#1840).
          ComicButton(
            key: const Key('add-friend-send'),
            onPressed: _busy ? null : _send,
            label: _busy ? t('friendSending') : t('friendSendRequest'),
          ),
        ],
      ),
    );
  }
}
