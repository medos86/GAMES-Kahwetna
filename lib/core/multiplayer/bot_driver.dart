// Bots d'une table en ligne (#2363). Approche retenue : un seul appareil calcule le
// coup et le publie comme un coup normal ; les autres le rejouent. Aucun appareil
// n'a donc besoin d'exécuter la même IA. Voir docs/multiplayer-bots.md.
import 'dart:async';

import '../../game/common.dart';
import '../../game/seeded_random.dart';
import 'game_sync.dart';
import 'online_game_rules.dart';

/// Programme [action] après [delay] et rend de quoi l'annuler.
typedef BotSchedule = void Function() Function(
  Duration delay,
  void Function() action,
);

void Function() _timerSchedule(Duration delay, void Function() action) =>
    Timer(delay, action).cancel;

/// Fait jouer les bots depuis cet appareil. L'hôte joue en premier ; les autres
/// joueurs prennent le relais l'un après l'autre s'il tarde (arrière-plan, réseau).
class BotDriver<S> {
  BotDriver({
    required this.sync,
    required this.rules,
    required this.seed,
    this.level = AiLevel.moyen,
    this.thinkDelay = const Duration(milliseconds: 900),
    this.fallbackDelay = const Duration(seconds: 8),
    this.onError,
    BotSchedule? schedule,
  }) : _schedule = schedule ?? _timerSchedule {
    sync.addListener(poke);
  }

  final GameSync<S> sync;
  final BotGameRules<S> rules;
  final int seed;
  final AiLevel level;

  /// Délai avant le coup d'un bot, pour que la table le voie jouer.
  final Duration thinkDelay;

  /// Attente ajoutée à chaque rang de remplaçant.
  final Duration fallbackDelay;

  final void Function(Object error)? onError;
  final BotSchedule _schedule;

  void Function()? _cancel;
  bool _busy = false;
  bool _disposed = false;

  /// Sel des tirages des bots, distinct de celui des donnes.
  static const _botDraw = 7;

  /// 0 pour l'hôte, puis les autres joueurs dans l'ordre des sièges ; -1 pour un
  /// spectateur.
  int get rank {
    final humans = [
      if (sync.players.contains(sync.hostId)) sync.hostId,
      for (final player in sync.players)
        if (player != null && player != sync.hostId) player,
    ];
    return humans.indexOf(sync.myUid);
  }

  int? get _botSeat {
    if (rules.isWaiting(sync.state) || rules.isOver(sync.state)) return null;
    final seat = rules.turnOf(sync.state);
    return seat != null && sync.players[seat] == null ? seat : null;
  }

  /// Programme le coup du bot dont c'est le tour. À appeler une fois au départ ;
  /// les changements suivants viennent de [sync].
  void poke() {
    _cancel?.call();
    _cancel = null;
    if (_disposed || _busy) return;
    final seat = _botSeat;
    final turnRank = rank;
    if (seat == null || turnRank < 0) return;
    final index = sync.applied;
    _cancel = _schedule(
      thinkDelay + fallbackDelay * turnRank,
      () => _play(seat, index),
    );
  }

  Future<void> _play(int seat, int index) async {
    _cancel = null;
    if (_disposed || _busy) return;
    if (sync.applied != index || _botSeat != seat) return poke();
    _busy = true;
    try {
      final moves = rules.botMoves(
        sync.state,
        level: level,
        random: seededRandom(seed, [index, _botDraw]),
      );
      for (final move in moves) {
        if (_disposed || _botSeat != seat) break;
        final refused = await sync.play(
          move.kind,
          payload: move.payload,
          seat: seat,
          auto: true,
        );
        if (refused != null) break;
      }
    } catch (error) {
      // Réseau coupé ou index déjà pris par un remplaçant : on réessaiera.
      onError?.call(error);
    } finally {
      _busy = false;
    }
    poke();
  }

  void dispose() {
    _disposed = true;
    _cancel?.call();
    _cancel = null;
    sync.removeListener(poke);
  }
}
