import 'package:material_ui/material_ui.dart';

import '../../core/avatars/avatar_catalog.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/comic_button.dart';
import '../../widgets/result_dialog.dart';
import '../../widgets/seat_info_line.dart';

/// Popup d'un joueur de la Chkobba, ouvert en touchant son avatar (#984) :
/// nombre de cartes gagnées et nombre de Chkobbas, lus dans l'état de jeu.
/// Se ferme par le bouton « Fermer » ou en touchant hors de la boîte.
class ChkobbaSeatInfo {
  const ChkobbaSeatInfo._();

  static Future<void> show(
    BuildContext context, {
    required String name,
    required int wonCards,
    required int chkobbas,
    required String avatarId,
    required AvatarState avatarState,
  }) {
    return ResultDialog.show<void>(
      context,
      dismissible: true,
      builder: (dialogContext) => ResultDialog(
        title: name,
        accent: ComicPalette.gold,
        children: [
          Center(
            child: AvatarView(
              avatarId: avatarId,
              state: avatarState,
              size: 72,
              semanticLabel: name,
            ),
          ),
          const SizedBox(height: 12),
          SeatInfoLine(
            label: Strings.seatWonCards,
            value: '$wonCards',
            valueKey: const ValueKey('seat-info:won'),
          ),
          SeatInfoLine(
            label: Strings.seatChkobbas,
            value: '$chkobbas',
            valueKey: const ValueKey('seat-info:chkobbas'),
          ),
        ],
        actions: [
          ComicButton(
            label: Strings.close,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }
}
