import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/reactions/reaction_mood.dart';
import '../core/services/persistent_game_controller.dart';
import '../core/services/reaction_stickers.dart';
import 'reaction_sticker.dart';

/// Durée d'affichage d'une réaction près d'un avatar (#763).
const Duration reactionShowDuration = Duration(seconds: 2);

/// Réactions en cours, par siège (#763).
class GameReactions extends ChangeNotifier {
  final Map<int, ReactionMood> _moods = {};
  final Map<int, Timer> _timers = {};
  VoidCallback? _unwatch;

  ReactionMood? moodOf(int seat) => _moods[seat];

  /// Montre [mood] près du siège [seat], sauf si le réglage BD est coupé.
  void show(int seat, ReactionMood mood) {
    if (!reactionStickers.value) return;
    _timers[seat]?.cancel();
    _moods[seat] = mood;
    _timers[seat] = Timer(reactionShowDuration, () {
      _moods.remove(seat);
      notifyListeners();
    });
    notifyListeners();
  }

  /// Compare l'état avant / après chaque notification de [controller].
  /// Un « Reprendre » remet l'état de référence sans réaction.
  void watch<S>(
    PersistentGameController controller,
    S Function() read,
    Map<int, ReactionMood> Function(S before, S now) detect,
  ) {
    var before = read();
    var jump = controller.jumpRevision;
    void listener() {
      final now = read();
      final previous = before;
      before = now;
      if (jump != controller.jumpRevision) {
        jump = controller.jumpRevision;
        return;
      }
      detect(previous, now).forEach(show);
    }

    controller.addListener(listener);
    _unwatch = () => controller.removeListener(listener);
  }

  @override
  void dispose() {
    _unwatch?.call();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
  }
}

/// Rend les réactions accessibles aux avatars de l'écran.
class ReactionScope extends InheritedNotifier<GameReactions> {
  const ReactionScope({
    super.key,
    required GameReactions reactions,
    required super.child,
  }) : super(notifier: reactions);
}

/// Pose le sticker du siège [seat] au coin de l'avatar [child].
/// Sans [ReactionScope], rend [child] seul.
class ReactionAnchor extends StatelessWidget {
  const ReactionAnchor({
    super.key,
    required this.seat,
    required this.child,
    this.onLeft = false,
  });

  final int seat;
  final Widget child;

  /// Sticker à gauche : pour un avatar collé au bord droit.
  final bool onLeft;

  @override
  Widget build(BuildContext context) {
    final mood = context
        .dependOnInheritedWidgetOfExactType<ReactionScope>()
        ?.notifier
        ?.moodOf(seat);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (mood != null)
          Positioned(
            top: -18,
            left: onLeft ? -22 : null,
            right: onLeft ? null : -22,
            child: ReactionSticker(mood: mood),
          ),
      ],
    );
  }
}
