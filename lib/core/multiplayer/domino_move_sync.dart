import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../game/common.dart';
import '../../game/domino.dart';
import '../../game/domino_perspective.dart';
import 'domino_online_rules.dart';

/// Synchronisation des coups de Domino en ligne (#2079).
///
/// Chaque coup est validé par [DominoOnlineRules] avant d'être écrit, puis
/// revalidé à la réception, dans l'ordre de son index. La salle garde l'état
/// dans son repère : la première place est [Player.player].

/// Coup écrit dans la salle. [kind] vaut `play`, `draw` ou `pass`.
class DominoMoveRecord {
  const DominoMoveRecord({
    required this.index,
    required this.playerId,
    required this.kind,
    this.tileId,
    this.side,
  });

  final int index;
  final String playerId;
  final String kind;
  final String? tileId;

  /// `left` ou `right` pour un coup `play`, sinon null.
  final String? side;

  Map<String, dynamic> toJson() => {
        'index': index,
        'playerId': playerId,
        'kind': kind,
        if (tileId != null) 'tileId': tileId,
        if (side != null) 'side': side,
      };

  /// Lève [FormatException] si la donnée reçue n'est pas un coup valide.
  factory DominoMoveRecord.fromJson(Map<String, dynamic> json) {
    final index = json['index'];
    final playerId = json['playerId'];
    final kind = json['kind'];
    final tileId = json['tileId'];
    final side = json['side'];
    if (index is! int ||
        playerId is! String ||
        kind is! String ||
        (tileId != null && tileId is! String) ||
        (side != null && side is! String)) {
      throw FormatException('coup de domino mal formé : $json');
    }
    return DominoMoveRecord(
      index: index,
      playerId: playerId,
      kind: kind,
      tileId: tileId as String?,
      side: side as String?,
    );
  }
}

/// Où les coups de Domino sont écrits et lus (implémentation : firestore_domino_move_store.dart).
abstract interface class DominoMoveStore {
  Future<void> append(DominoMoveRecord move);

  /// Coups d'index supérieur ou égal à [index].
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index);
}

/// Une partie de Domino en ligne vue depuis un appareil.
class DominoOnlineMatch {
  DominoOnlineMatch({
    required this.store,
    required this.myUid,
    required this.players,
    required DominoState state,
    this.onIllegal,
  })  : _state = state,
        _dealKey = [
          for (final t in state.hands[Player.player]!) t.id,
          for (final t in state.hands[Player.opponent]!) t.id,
          for (final t in state.boneyard) t.id,
        ].join(',') {
    if (!players.contains(myUid)) {
      throw ArgumentError.value(myUid, 'myUid', 'joueur absent de la partie');
    }
  }

  final DominoMoveStore store;
  final String myUid;

  /// Identifiants dans l'ordre de la salle : le premier a la place [Player.player].
  final List<String> players;

  /// Appelé quand un coup reçu est refusé par les règles (le coup n'est pas appliqué).
  final void Function(String reason)? onIllegal;

  /// Appelé après chaque changement d'état, local ou reçu.
  void Function()? onChanged;

  /// Ordre de la première donne (commun aux deux appareils) : les manches
  /// suivantes en sont dérivées, sans aucune lecture ni écriture Firebase.
  final String _dealKey;

  DominoState _state;
  int _applied = 0;

  /// Sortie de la partie : publie le départ pour donner le forfait à l'adversaire (#2241).
  Future<void> Function()? onLeave;

  /// Gagnant par forfait annoncé par la salle, ou null tant qu'il n'y en a pas (#2241).
  Stream<String?>? forfeits;

  StreamSubscription<String?>? _forfeitSub;
  bool _forfeited = false;

  /// Vrai quand la partie s'est finie parce qu'un joueur est parti.
  bool get forfeited => _forfeited;

  /// Derniers coups reçus : rejoués après le passage à la manche suivante.
  List<DominoMoveRecord> _inbox = const [];
  StreamSubscription<List<DominoMoveRecord>>? _sub;

  /// État dans le repère de la salle.
  DominoState get roomState => _state;

  /// Nombre de coups déjà appliqués.
  int get applied => _applied;

  /// Place de ce joueur dans le repère de la salle.
  Player get mySeat => seatOf(myUid);

  /// Place d'un identifiant dans le repère de la salle.
  Player seatOf(String uid) =>
      players.indexOf(uid) == 0 ? Player.player : Player.opponent;

  /// Vue de ce joueur : sa main visible, la main adverse et la pioche masquées.
  DominoState get viewState {
    final seated = mySeat == Player.player ? _state : flipDominoState(_state);
    return maskDominoStateFor(seated, Player.player);
  }

  /// Écoute la salle : chaque écriture relance la réception des coups manquants.
  void start() {
    _sub ??= store.watchMovesFrom(_applied).listen(receive);
    _forfeitSub ??= forfeits?.listen(
      (uid) {
        if (uid != null) forfeit(uid);
      },
      // Suivi de la salle interrompu : la partie continue.
      onError: (Object _) {},
    );
  }

  /// Termine la partie au profit de [winnerUid]. Sans effet si elle est déjà finie.
  void forfeit(String winnerUid) {
    if (_state.matchWinner != null || !players.contains(winnerUid)) return;
    final winner = seatOf(winnerUid);
    _forfeited = true;
    _state = _state.copyWith(
      roundWinner: winner,
      matchWinner: winner,
      pointsAwarded: 0,
    );
    onChanged?.call();
  }

  Future<void> stop() async {
    final leave = onLeave;
    onLeave = null;
    await _forfeitSub?.cancel();
    _forfeitSub = null;
    await _sub?.cancel();
    _sub = null;
    // Partie finie : quitter l'écran ne donne aucun forfait.
    if (leave != null && _state.matchWinner == null) await leave();
  }

  /// Joue une pierre. Renvoie la raison du refus, ou null si le coup est parti.
  Future<String?> play(String tileId, DominoSide side) {
    return _submit(
      DominoPlay(mySeat, tileId, side),
      DominoMoveRecord(
        index: 0,
        playerId: myUid,
        kind: 'play',
        tileId: tileId,
        side: side.name,
      ),
    );
  }

  /// Pioche une pierre. Renvoie la raison du refus, ou null si le coup est parti.
  Future<String?> draw() => _submit(
        DominoDraw(mySeat),
        DominoMoveRecord(index: 0, playerId: myUid, kind: 'draw'),
      );

  /// Passe son tour. Renvoie la raison du refus, ou null si le coup est parti.
  Future<String?> pass() => _submit(
        DominoPass(mySeat),
        DominoMoveRecord(index: 0, playerId: myUid, kind: 'pass'),
      );

  Future<String?> _submit(DominoMove move, DominoMoveRecord record) async {
    final reason = dominoOnlineRules.validate(_state, move);
    if (reason != null) return reason;
    final index = _applied;
    _state = dominoOnlineRules.apply(_state, move);
    _applied++;
    onChanged?.call();
    await store.append(
      DominoMoveRecord(
        index: index,
        playerId: record.playerId,
        kind: record.kind,
        tileId: record.tileId,
        side: record.side,
      ),
    );
    return null;
  }

  /// Passe à la manche suivante après une manche finie (#2080). Sans effet sinon.
  void nextRound() {
    final winner = _state.roundWinner;
    if (winner == null || _state.matchWinner != null) return;
    final round = _state.round + 1;
    _state = dominoRoundFromDeck(
      _deckFor(round),
      targetScore: _state.targetScore,
      scores: _state.scores,
      round: round,
      starter: winner,
      roundHistory: _state.roundHistory,
    );
    onChanged?.call();
    receive(_inbox);
  }

  /// Mélange identique sur les deux appareils : tri par empreinte.
  List<DominoTile> _deckFor(int round) {
    String rank(DominoTile t) =>
        sha256.convert(utf8.encode('$_dealKey|$round|${t.id}')).toString();
    return dominoOrderedDeck()..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  /// Applique les coups reçus dans l'ordre. Un coup déjà vu est ignoré ; un trou
  /// dans les index attend le coup manquant.
  void receive(List<DominoMoveRecord> moves) {
    _inbox = moves;
    final ordered = [...moves]..sort((a, b) => a.index.compareTo(b.index));
    var changed = false;
    for (final record in ordered) {
      if (record.index < _applied) continue;
      if (record.index != _applied) break;
      // Coup de la manche suivante : gardé jusqu'à ce que ce joueur y passe.
      if (_state.roundWinner != null) break;
      final move = _moveOf(record);
      final reason = move == null
          ? 'coup de domino inconnu'
          : dominoOnlineRules.validate(_state, move);
      if (move == null || reason != null) {
        onIllegal?.call(reason ?? 'coup de domino inconnu');
        break;
      }
      _state = dominoOnlineRules.apply(_state, move);
      _applied++;
      changed = true;
    }
    if (changed) onChanged?.call();
  }

  DominoMove? _moveOf(DominoMoveRecord record) {
    if (!players.contains(record.playerId)) return null;
    final who = seatOf(record.playerId);
    switch (record.kind) {
      case 'play':
        final tileId = record.tileId;
        final side = record.side;
        if (tileId == null || side == null) return null;
        final sideValue = DominoSide.values.where((s) => s.name == side);
        if (sideValue.isEmpty) return null;
        return DominoPlay(who, tileId, sideValue.first);
      case 'draw':
        return DominoDraw(who);
      case 'pass':
        return DominoPass(who);
    }
    return null;
  }
}
