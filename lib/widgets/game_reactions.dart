import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import '../core/reactions/reaction_mood.dart';
import '../core/services/persistent_game_controller.dart';
import '../core/services/reaction_stickers.dart';
import 'reaction_sticker.dart';

/// Durée d'affichage d'une réaction près d'un avatar (#763).
const Duration reactionShowDuration = Duration(seconds: 2);

/// Réactions par siège (#763) : une seule affichée à la fois, les autres
/// attendent leur tour.
class GameReactions extends ChangeNotifier {
  /// Sièges en attente, dans l'ordre d'arrivée.
  final LinkedHashMap<int, ReactionMood> _pending = LinkedHashMap();
  int? _seat;
  ReactionMood? _mood;
  Timer? _timer;
  VoidCallback? _unwatch;

  ReactionMood? moodOf(int seat) => seat == _seat ? _mood : null;

  /// Montre [mood] près du siège [seat], sauf si le réglage BD est coupé.
  void show(int seat, ReactionMood mood) {
    if (!reactionStickers.value) return;
    if (_seat == null || _seat == seat) {
      _display(seat, mood);
    } else {
      _pending[seat] = mood;
    }
  }

  /// Retire la réaction affichée et celles en attente.
  void clear() {
    _timer?.cancel();
    _pending.clear();
    if (_seat == null) return;
    _seat = null;
    _mood = null;
    notifyListeners();
  }

  void _display(int seat, ReactionMood mood) {
    _timer?.cancel();
    _seat = seat;
    _mood = mood;
    _timer = Timer(reactionShowDuration, _next);
    notifyListeners();
  }

  void _next() {
    if (_pending.isEmpty || !reactionStickers.value) {
      clear();
      return;
    }
    final seat = _pending.keys.first;
    _display(seat, _pending.remove(seat)!);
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
        clear();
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
    _timer?.cancel();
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

  /// Bulle tournée vers la gauche : pour un avatar collé au bord droit.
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
            top: -24,
            // La bulle grandit vers le centre de l'écran.
            right: onLeft ? -6 : -28,
            child: ReactionSticker(mood: mood),
          ),
      ],
    );
  }
}
