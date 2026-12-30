import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/multiplayer/publish_local_name.dart';
import '../../core/services/profile_store.dart';
import '../../core/services/pseudo.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/pressable.dart';
import '../../widgets/pseudo_tag_text.dart';
import 'avatar_picker.dart';
import 'pseudo_messages.dart';

/// Section « Profil » (issue #547) : avatar cliquable qui ouvre la grille de choix (#548).
/// Le pseudo est définitif (#2243) : il n'est saisissable que tant qu'il est vide.
class ProfileSection extends StatefulWidget {
  const ProfileSection({
    super.key,
    this.showTitle = true,
    this.loadTag = loadOwnTag,
  });

  /// Publie le pseudo puis renvoie son tag (injecté pour les tests).
  final Future<String?> Function(String name) loadTag;

  /// Faux quand l'écran fournit déjà le titre de section (#2245).
  final bool showTitle;

  @override
  State<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<ProfileSection> {
  final TextEditingController _controller = TextEditingController();
  PlayerProfile? _profile;
  String? _error;
  String? _tag;

  @override
  void initState() {
    super.initState();
    loadProfile().then((profile) {
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _controller.text = profile.name;
      });
      unawaited(_showTag(profile.name));
    });
  }

  Future<void> _showTag(String name) async {
    if (name.isEmpty) return;
    final tag = await widget.loadTag(name);
    if (!mounted || tag == null) return;
    setState(() => _tag = tag);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final profile = _profile;
    if (profile == null || profile.name.isNotEmpty) return;
    final name = _controller.text.trim();
    final error = validatePseudo(name);
    if (error != null) {
      setState(() => _error = pseudoErrorMessage(error));
      return;
    }
    final updated = PlayerProfile(name: name, avatarId: profile.avatarId);
    await saveProfile(updated);
    unawaited(_showTag(updated.name));
    if (!mounted) return;
    setState(() {
      _profile = updated;
      _error = null;
    });
  }

  Future<void> _pickAvatar() async {
    final profile = _profile;
    if (profile == null) return;
    final chosen = await showAvatarPicker(context, currentId: profile.avatarId);
    if (chosen == null || chosen == profile.avatarId || !mounted) return;
    final updated = PlayerProfile(name: profile.name, avatarId: chosen);
    await saveProfile(updated);
    if (!mounted) return;
    setState(() => _profile = updated);
    // Retour visuel après enregistrement (issue #637).
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(Strings.avatarUpdated)));
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) return const SizedBox(height: 96);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showTitle) ...[
          Text(
            Strings.profileSection.toUpperCase(),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              color: ComicPalette.ink,
            ),
          ),
          const SizedBox(height: 8),
        ],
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
            if (profile.name.isEmpty) ...[
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: pseudoMaxLength,
                  decoration: InputDecoration(
                    labelText: Strings.profileName,
                    helperText: Strings.pseudoLocked,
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
            ] else
              Expanded(
                child: _LockedName(name: profile.name, tag: _tag),
              ),
          ],
        ),
      ],
    );
  }
}

/// Pseudo en lecture seule, avec un cadenas (#2243).
class _LockedName extends StatelessWidget {
  const _LockedName({required this.name, this.tag});

  final String name;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          key: const Key('profile-name'),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 22,
            color: ComicPalette.ink,
          ),
        ),
        if (tag != null) PseudoTagText(tag: tag!),
        Row(
          children: [
            const Icon(Icons.lock, size: 14, color: ComicPalette.ink),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                Strings.pseudoLocked,
                style: const TextStyle(fontSize: 12, color: ComicPalette.ink),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
