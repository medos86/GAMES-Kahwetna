// Synchronisation générique d'un jeu en ligne (#2361) : un nouveau jeu fournit ses
// règles ([SeatGameRules]), l'ordre, la validation, le rejeu et la reprise sont ici.
import 'dart:async';

import 'move_envelope.dart';
import 'move_log.dart';
import 'online_game_rules.dart';

/// Une partie en ligne vue depuis un appareil.
class GameSync<S> {
  GameSync({
    required this.rules,
    required this.store,
    required List<String?> players,
    required this.myUid,
    required S initial,
    this.hostId,
    this.onIllegal,
    this.onError,
  })  : players = List.of(players),
        _state = initial;

  final SeatGameRules<S> rules;
  final MoveEnvelopeStore store;

  /// Identifiant du joueur de chaque siège ; null pour un bot.
  final List<String?> players;

  final String myUid;

  /// Joueur qui écrit d'abord les coups des bots. Les autres joueurs de la table
  /// peuvent le faire à sa place (voir BotDriver).
  String? hostId;

  /// Coup reçu refusé : il n'est pas appliqué et la suite attend.
  void Function(MoveEnvelope move, String reason)? onIllegal;

  /// Erreur de l'écoute (réseau, droits).
  void Function(Object error)? onError;

  /// Appelé après chaque coup appliqué, local ou reçu.
  void Function(MoveEnvelope move, S before, S after)? onMove;

  /// Appelé quand l'état revient en arrière : un coup local n'est pas parti.
  void Function()? onRolledBack;

  final List<void Function()> _listeners = [];

  /// [listener] est appelé après chaque changement d'état ou de compteur.
  void addListener(void Function() listener) => _listeners.add(listener);

  void removeListener(void Function() listener) => _listeners.remove(listener);

  void _changed() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  final MoveLog _log = MoveLog();
  S _state;
  List<MoveEnvelope> _inbox = const [];
  StreamSubscription<List<MoveEnvelope>>? _sub;

  S get state => _state;

  /// Nombre de coups déjà appliqués.
  int get applied => _log.applied;

  /// Siège de ce joueur, ou -1 s'il n'est pas à la table.
  int get mySeat => players.indexOf(myUid);

  /// Vrai si [playerId] a le droit d'écrire les coups du siège [seat].
  bool _owns(String playerId, int seat) {
    if (seat < 0 || seat >= players.length) return false;
    final owner = players[seat];
    if (owner != null) return playerId == owner;
    // Place d'un bot : tout joueur de la table peut écrire son coup. Un index ne
    // s'écrit qu'une fois, donc tous les appareils appliquent le même.
    return playerId == hostId || players.contains(playerId);
  }

  String? _refusal(MoveEnvelope move) {
    if (!_owns(move.playerId, move.seat)) return 'siège d\'un autre joueur';
    if (!rules.canAct(_state, move.seat)) return 'hors tour';
    return rules.validate(_state, move);
  }

  /// Joue un coup local : vérifié, appliqué tout de suite, puis envoyé. [seat]
  /// sert à l'hôte pour faire jouer un bot. Renvoie la raison du refus, ou null
  /// si le coup est parti. Lève si l'envoi échoue (l'état est alors rétabli).
  Future<String?> play(
    String kind, {
    Map<String, Object?> payload = const {},
    int? seat,
    bool auto = false,
  }) async {
    final move = MoveEnvelope(
      index: _log.applied,
      playerId: myUid,
      seat: seat ?? mySeat,
      kind: kind,
      payload: payload,
      auto: auto,
    );
    final reason =
        rules.isWaiting(_state) ? 'partie en attente' : _refusal(move);
    if (reason != null) return reason;
    final before = _state;
    _state = rules.apply(before, move);
    final sent = _log.commit(
      (_) => store.append(move),
      undo: () => _state = before,
    );
    onMove?.call(move, before, _state);
    _changed();
    try {
      await sent;
    } catch (_) {
      onRolledBack?.call();
      _changed();
      // Le coup qui occupe cet index a pu arriver pendant l'envoi : on relit.
      await _restart();
      rethrow;
    }
    return null;
  }

  /// Applique les coups reçus, dans l'ordre de leur index.
  void receive(List<MoveEnvelope> moves) {
    _inbox = moves;
    final from = _log.applied;
    _log.replay<MoveEnvelope>(moves, (m) => m.index, (move) {
      if (rules.isWaiting(_state)) return false;
      final reason = _refusal(move);
      if (reason != null) {
        onIllegal?.call(move, reason);
        return false;
      }
      final before = _state;
      _state = rules.apply(before, move);
      onMove?.call(move, before, _state);
      return true;
    });
    if (_log.applied != from) _changed();
  }

  /// Passe une étape locale (manche suivante), puis rejoue les coups en attente.
  void resume([S Function(S state)? advance]) {
    _state = (advance ?? rules.advance)(_state);
    receive(_inbox);
    _changed();
  }

  /// Écoute la salle à partir du premier coup pas encore appliqué : une
  /// reconnexion ne relit pas toute la partie.
  void start() {
    _sub ??= store
        .watchMovesFrom(_log.applied)
        .listen(receive, onError: (Object e) => onError?.call(e));
  }

  Future<void> _restart() async {
    if (_sub == null) return;
    await stop();
    start();
  }

  Future<void> stop() async {
    final sub = _sub;
    _sub = null;
    _inbox = const [];
    await sub?.cancel();
  }
}
