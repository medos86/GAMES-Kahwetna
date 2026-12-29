import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/multiplayer/in_game_status.dart';
import '../../../core/multiplayer/forfeit.dart';
import '../../../core/stats/game_record.dart';
import '../../../core/stats/game_result_mapping.dart';
import '../../../core/multiplayer/invite_text.dart';
import '../../../core/multiplayer/room_snapshot.dart';
import '../chkobba_screen.dart';
import 'online_chkobba_controller.dart';
import 'online_phase.dart';
import 'waiting_countdown.dart';
import '../../../core/i18n/app_language.dart';
import '../../../widgets/comic/comic_back_leading.dart';
import '../../../widgets/forfeit_dialog.dart';

/// Écran de la Chkobba en ligne : attente, tour du joueur, fin de partie (issue #1348).
///
/// Quand [room] est fourni, l'écran suit la salle : dès que les deux joueurs
/// sont présents, il passe en « Partie lancée » (issue #1557). Si [startGame]
/// est fourni, il lance alors la partie et affiche le plateau (issue #1570).
class OnlineChkobbaView extends StatefulWidget {
  const OnlineChkobbaView({
    super.key,
    required this.roomCode,
    required this.phase,
    this.iWon,
    this.room,
    this.startGame,
    this.onLeave,
    this.onCancel,
    this.autoShare = false,
    this.myUid,
  });

  final String roomCode;

  /// Identifiant de ce joueur : sert à retrouver le pseudo réel de l'adversaire
  /// dans la salle (null : pseudo d'adversaire générique).
  final String? myUid;
  final OnlinePhase phase;

  /// Renseigné seulement en fin de partie : vrai si ce joueur a gagné.
  final bool? iWon;

  /// Suivi en temps réel de la salle. Null : pas de suivi (tests, mode hors ligne).
  final Stream<RoomSnapshot?>? room;

  /// Crée la partie une fois la salle pleine. Null : pas de plateau (tests).
  final Future<OnlineChkobbaController> Function(List<String> players)?
      startGame;

  /// Annule la table en attente (#1637). Null : pas de bouton « Annuler ».
  final Future<void> Function()? onCancel;

  /// Sortie en cours de partie : marque le joueur hors-ligne (forfait côté adversaire, #1838).
  final Future<void> Function()? onLeave;

  /// Ouvre la feuille de partage dès l'arrivée en attente (#1637).
  final bool autoShare;

  @override
  State<OnlineChkobbaView> createState() => _OnlineChkobbaViewState();
}

const String _inviteGoneMessage = 'Ton invitation a été refusée ou annulée.';
const String _inviteExpiredMessage = "Pas de réponse : l'invitation a expiré.";

class _OnlineChkobbaViewState extends State<OnlineChkobbaView> {
  StreamSubscription<RoomSnapshot?>? _sub;
  bool _started = false;
  List<String> _players = const [];
  String? _opponentName;
  bool _starting = false;
  String? _startError;
  OnlineChkobbaController? _controller;
  // Forfait reçu avant que la partie soit prête : appliqué dès son arrivée.
  String? _forfeitWinner;
  // Fermeture en cours (expiration, refus) : évite une double fermeture.
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
    if (widget.autoShare) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _share();
      });
    }
  }

  bool get _arabic => Localizations.localeOf(context).languageCode == 'ar';

  /// Ouvre la feuille de partage native avec le texte d'invitation (#1637).
  Future<void> _share() async {
    try {
      await Share.share(buildInviteText(widget.roomCode, arabic: _arabic));
    } catch (error) {
      // Pas de feuille de partage (plateforme sans support) : le code reste affiché.
      debugPrint('Partage impossible ($error)');
    }
  }

  Future<void> _cancel() async {
    final cancel = widget.onCancel;
    if (cancel == null) return;
    try {
      await cancel();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      debugPrint('Annulation impossible ($error)');
      if (mounted) {
        setState(() => _startError = 'Annulation impossible : réessaie');
      }
    }
  }

  /// Ferme l'écran d'attente : annule la table (libère aussi la réservation) et montre [message].
  Future<void> _closeWithMessage(String message) async {
    if (_closing || _started) return;
    _closing = true;
    final cancel = widget.onCancel;
    if (cancel != null) {
      try {
        await cancel();
      } catch (error) {
        // La salle peut déjà être supprimée (refus de l'ami) : on ferme quand même.
        debugPrint('Fermeture de la table ($error)');
      }
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
    Navigator.of(context).pop();
  }

  @override
  void didUpdateWidget(OnlineChkobbaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room != widget.room) {
      _sub?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    final room = widget.room;
    if (room == null) return;
    _sub = room.listen(
      (snapshot) {
        // Forfait annoncé par la salle (#1688) : transmis même après le démarrage.
        final winner = snapshot?.forfeitWinnerUid;
        if (winner != null) {
          _forfeitWinner = winner;
          _applyForfeit();
        }
        // Salle supprimée pendant l'attente : l'ami a refusé, ou l'invitation a expiré (#1917).
        if (snapshot == null &&
            !_started &&
            widget.phase == OnlinePhase.waitingOpponent) {
          _closeWithMessage(_inviteGoneMessage).ignore();
          return;
        }
        if (_started || snapshot == null || !snapshot.started) return;
        if (!mounted) return;
        setState(() {
          _started = true;
          _players = snapshot.players;
          _opponentName = _pseudoOf(snapshot);
        });
        _maybeStartGame();
      },
      onError: (Object error) {
        // Une erreur de suivi n'arrête pas l'écran : il reste sur sa phase.
        debugPrint('Salle ${widget.roomCode} : suivi interrompu ($error)');
      },
    );
  }

  /// Termine la partie et prévient le joueur, une seule fois (#1688).
  void _applyForfeit() {
    final winner = _forfeitWinner;
    if (winner == null || !mounted) return;
    if (_controller?.onForfeit(winner) ?? false) {
      unawaited(showForfeitDialog(context, won: winner == widget.myUid));
    }
  }

  /// Pseudo réel de l'adversaire, lu dans la salle (null si absent).
  String? _pseudoOf(RoomSnapshot snapshot) {
    final uid = widget.myUid;
    if (uid == null) return null;
    final index = snapshot.players.indexWhere((p) => p != uid);
    if (index < 0 || index >= snapshot.names.length) return null;
    final name = snapshot.names[index].trim();
    return name.isEmpty ? null : name;
  }

  /// Lance la partie une seule fois, quand la salle est pleine.
  void _maybeStartGame() {
    final start = widget.startGame;
    if (start == null || _starting || _controller != null) return;
    _starting = true;
    unawaited(
      start(_players).then<void>(
        (controller) {
          if (!mounted) {
            controller.dispose();
            return;
          }
          setState(() {
            _controller = controller;
            _starting = false;
          });
          _applyForfeit();
        },
        onError: (Object error) {
          debugPrint(
            'Salle ${widget.roomCode} : lancement impossible ($error)',
          );
          if (!mounted) return;
          setState(() {
            _starting = false;
            _startError = 'Partie impossible à lancer : vérifie le réseau';
          });
        },
      ),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    final leave = widget.onLeave;
    if (leave != null &&
        shouldLeaveForfeit(gameOver: _controller?.gameOver ?? false)) {
      recordGameEnd(abandonedRecord(
        game: 'chkobba',
        mode: kStatsModeOnline,
        at: DateTime.now(),
      ));
      unawaited(leave());
    }
    _controller?.dispose();
    super.dispose();
  }

  /// Phase affichée : la phase d'origine, sauf quand la salle vient de se remplir.
  OnlinePhase get _effectivePhase {
    final waiting = widget.phase == OnlinePhase.waitingOpponent ||
        widget.phase == OnlinePhase.connecting;
    return _started && waiting ? OnlinePhase.started : widget.phase;
  }

  String get _message {
    final error = _startError;
    if (error != null) return error;
    switch (_effectivePhase) {
      case OnlinePhase.connecting:
        return t('chkOnlineConnecting');
      case OnlinePhase.waitingOpponent:
        return t('chkOnlineWaiting');
      case OnlinePhase.started:
        return t('chkOnlineStarted');
      case OnlinePhase.yourTurn:
        return t('chkOnlineYourTurn');
      case OnlinePhase.opponentTurn:
        return t('chkOnlineOpponentTurn');
      case OnlinePhase.finished:
        if (widget.iWon == true) return t('chkOnlineWon');
        if (widget.iWon == false) return t('chkOnlineLost');
        return t('chkOnlineEnded');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null) {
      // Même écran que le solo : seule la source de la partie change.
      return InGame(
        child: ChkobbaScreen(
          online: controller,
          targetScore: controller.targetScore,
          mode: controller.mode,
          opponentName: _opponentName,
        ),
      );
    }
    final showCode = _effectivePhase == OnlinePhase.waitingOpponent;
    // Attente bloquante (#1917) : seul « Annuler la table » quitte l'écran, pas le bouton retour.
    final isWaiting = _effectivePhase == OnlinePhase.waitingOpponent;
    final blocking = isWaiting && widget.onCancel != null;
    return PopScope(
      canPop: !blocking,
      child: Scaffold(
        appBar: AppBar(
          leading: const ComicBackLeading(),
          leadingWidth: 170,
          title: const Text('Chkobba en ligne'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _message,
                key: const Key('online-message'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_effectivePhase == OnlinePhase.waitingOpponent ||
                  _effectivePhase == OnlinePhase.connecting) ...[
                const SizedBox(height: 16),
                WaitingCountdown(
                  onExpired: _effectivePhase == OnlinePhase.waitingOpponent
                      ? () => _closeWithMessage(_inviteExpiredMessage).ignore()
                      : null,
                ),
              ],
              if (showCode) ...[
                const SizedBox(height: 16),
                const Text('Code de la salle'),
                SelectableText(
                  widget.roomCode,
                  key: const Key('online-room-code'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('invite-share'),
                  onPressed: _share,
                  child: const Text('Partager l\'invitation'),
                ),
                TextButton(
                  key: const Key('invite-copy'),
                  onPressed: () => Clipboard.setData(
                    ClipboardData(text: widget.roomCode),
                  ),
                  child: const Text('Copier le code'),
                ),
                if (widget.onCancel != null)
                  OutlinedButton(
                    key: const Key('invite-cancel'),
                    onPressed: _cancel,
                    child: const Text('Annuler la table'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
