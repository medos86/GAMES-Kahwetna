import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/multiplayer/publish_local_name.dart';
import '../../core/services/profile_store.dart';
import '../../core/services/pseudo.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/pressable.dart';
import 'avatar_picker.dart';
import 'pseudo_messages.dart';

/// Section « Profil » des Paramètres (issue #547) : pseudo éditable, avatar cliquable
/// qui ouvre la grille de choix (issue #548).
class ProfileSection extends StatefulWidget {
  const ProfileSection({super.key});

  @override
  State<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<ProfileSection> {
  final TextEditingController _controller = TextEditingController();
  PlayerProfile? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    loadProfile().then((profile) {
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _controller.text = profile.name;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final profile = _profile;
    if (profile == null) return;
    final name = _controller.text.trim();
    final error = validatePseudo(name);
    if (error != null) {
      setState(() => _error = pseudoErrorMessage(error));
      return;
    }
    final updated = PlayerProfile(name: name, avatarId: profile.avatarId);
    await saveProfile(updated);
    unawaited(publishLocalName(updated.name));
    if (!mounted) return;
    setState(() {
      _profile = updated;
      _error = null;
    });
  }

  Future<void> _pickAvatar() async {
    final profile = _profile;
    if (profile == null) return;
    final chosen = await showAvatarPicker(
      context,
      currentId: profile.avatarId,
    );
    if (chosen == null || chosen == profile.avatarId || !mounted) return;
    final updated = PlayerProfile(name: profile.name, avatarId: chosen);
    await saveProfile(updated);
    if (!mounted) return;
    setState(() => _profile = updated);
    // Retour visuel après enregistrement (issue #637).
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(Strings.avatarUpdated)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) return const SizedBox(height: 96);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Strings.profileSection.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            color: ComicPalette.ink,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Pressable(
              semanticLabel: Strings.profileChangeAvatar,
              onTap: () => _pickAvatar(),
              child: AvatarView(
                avatarId: profile.avatarId,
                size: 72,
                semanticLabel: profile.name,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextField(
                controller: _controller,
                maxLength: pseudoMaxLength,
                decoration: InputDecoration(
                  labelText: Strings.profileName,
                  errorText: _error,
                  counterText: '',
                ),
                onEditingComplete: () => _save(),
              ),
            ),
            TextButton(
              onPressed: () => _save(),
              child: Text(Strings.profileSave),
            ),
          ],
        ),
      ],
    );
  }
}
