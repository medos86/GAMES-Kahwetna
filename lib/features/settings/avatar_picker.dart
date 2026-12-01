import 'package:material_ui/material_ui.dart';

import '../../core/avatars/avatar_catalog.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/pressable.dart';

/// Grille de choix d'avatar en bottom sheet (issue #548).
/// Retourne l'identifiant choisi, ou null si annulé. [takenIds] : avatars pris (#549).
Future<String?> showAvatarPicker(
  BuildContext context, {
  required String currentId,
  Set<String> takenIds = const {},
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    // Sans cela, la feuille est plafonnée à 9/16 de l'écran (#1212).
    isScrollControlled: true,
    builder: (_) => _AvatarPickerSheet(
      currentId: currentId,
      takenIds: takenIds,
    ),
  );
}

/// Feuille de choix (issues #637, #1212) : fond doux, aperçu en carte en haut,
/// grille de cartes blanches à sélection visible sans seulement la couleur,
/// validation explicite (Choisir / Annuler).
class _AvatarPickerSheet extends StatefulWidget {
  const _AvatarPickerSheet({required this.currentId, required this.takenIds});

  final String currentId;
  final Set<String> takenIds;

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late String _selected = widget.currentId;

  @override
  Widget build(BuildContext context) {
    // Toucher un avatar ne fait que l'aperçu : rien n'est enregistré avant Choisir.
    final isCurrent = _selected == widget.currentId;
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ComicPalette.calmSkyTop, ComicPalette.calmMintBottom],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                Strings.pickerTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: ComicPalette.ink,
                ),
              ),
              const SizedBox(height: 14),
              _PreviewCard(
                avatarId: _selected,
                label: isCurrent
                    ? Strings.pickerCurrent
                    : Strings.pickerPreview,
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  for (final avatar in avatarCatalog)
                    _Choice(
                      avatarId: avatar.id,
                      selected: avatar.id == _selected,
                      taken: widget.takenIds.contains(avatar.id),
                      onTap: () => setState(() => _selected = avatar.id),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(Strings.pickerCancel),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(_selected),
                      child: Text(Strings.pickerConfirm),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte d'aperçu : avatar agrandi et libellé (Actuel / Aperçu).
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.avatarId, required this.label});

  final String avatarId;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: ComicPalette.tileFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ComicPalette.tileBorder, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AvatarView(
            avatarId: avatarId,
            size: 84,
            semanticLabel: avatarId,
          ),
          const SizedBox(width: 14),
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: ComicPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte d'un avatar. Sélection : contour bleu épais et pastille ✓ (pas
/// seulement la couleur). Pris : estompé avec l'étiquette « Pris » (#549).
class _Choice extends StatelessWidget {
  const _Choice({
    required this.avatarId,
    required this.selected,
    required this.taken,
    required this.onTap,
  });

  final String avatarId;
  final bool selected;
  final bool taken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Pressable(
        semanticLabel: avatarId,
        onTap: taken ? null : onTap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: taken ? 0.35 : 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ComicPalette.tileFill,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? ComicPalette.tunisBlue
                        : ComicPalette.tileBorder,
                    width: selected ? 4 : 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: AvatarView(
                    avatarId: avatarId,
                    size: 56,
                    semanticLabel: avatarId,
                  ),
                ),
              ),
            ),
            if (selected)
              const Positioned(
                top: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ComicPalette.tunisBlue,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.check,
                      size: 14,
                      color: ComicPalette.white,
                    ),
                  ),
                ),
              ),
            if (taken)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: ComicPalette.ink,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  child: Text(
                    Strings.pickerTaken,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: ComicPalette.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
