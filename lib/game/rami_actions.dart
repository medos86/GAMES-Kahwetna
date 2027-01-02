part of 'rami.dart';

// Actions du Rami (#2362) : tout changement de la partie est un objet sérialisable
// appliqué par le moteur. Même graine et mêmes actions donnent le même état.

sealed class RamiAction {
  const RamiAction();

  /// Nom stable de l'action dans un coup envoyé.
  String get type;

  /// Paramètres de l'action.
  Map<String, Object?> get data => const {};

  Map<String, Object?> toJson() => {'type': type, ...data};

  /// Lève [FormatException] sur une action inconnue ou incomplète.
  static RamiAction fromJson(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      if (value is String) return value;
      throw FormatException('action Rami sans $key', json);
    }

    return switch (json['type']) {
      'draw' => const RamiDraw(),
      'takeDiscard' => const RamiTakeDiscard(),
      'returnTaken' => const RamiReturnTaken(),
      'pose' => json['cards'] is List
          ? RamiPose([for (final id in json['cards'] as List) id as String])
          : throw FormatException('action Rami sans cards', json),
      'cancel' => const RamiCancel(),
      'layOff' =>
        RamiLayOff(text('card'), text('meld'), left: json['left'] == true),
      'takeBackMeld' => RamiTakeBack(text('meld')),
      'takeBackCard' => RamiTakeBackCard(text('card'), text('meld')),
      'move' => RamiMoveCard(text('card'), text('from'), text('to')),
      'takeJoker' => RamiTakeJoker(text('card'), text('meld')),
      'discard' => RamiDiscard(text('card')),
      'nextRound' => const RamiNextRound(),
      _ => throw FormatException('action Rami inconnue', json),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is RamiAction && other.toJson().toString() == toJson().toString();

  @override
  int get hashCode => toJson().toString().hashCode;
}

final class RamiDraw extends RamiAction {
  const RamiDraw();

  @override
  String get type => 'draw';
}

final class RamiTakeDiscard extends RamiAction {
  const RamiTakeDiscard();

  @override
  String get type => 'takeDiscard';
}

final class RamiReturnTaken extends RamiAction {
  const RamiReturnTaken();

  @override
  String get type => 'returnTaken';
}

final class RamiPose extends RamiAction {
  const RamiPose(this.cardIds);

  final List<String> cardIds;

  @override
  String get type => 'pose';

  @override
  Map<String, Object?> get data => {'cards': cardIds};
}

final class RamiCancel extends RamiAction {
  const RamiCancel();

  @override
  String get type => 'cancel';
}

final class RamiLayOff extends RamiAction {
  const RamiLayOff(this.cardId, this.meldId, {this.left = false});

  final String cardId;
  final String meldId;
  final bool left;

  @override
  String get type => 'layOff';

  @override
  Map<String, Object?> get data =>
      {'card': cardId, 'meld': meldId, 'left': left};
}

final class RamiTakeBack extends RamiAction {
  const RamiTakeBack(this.meldId);

  final String meldId;

  @override
  String get type => 'takeBackMeld';

  @override
  Map<String, Object?> get data => {'meld': meldId};
}

final class RamiTakeBackCard extends RamiAction {
  const RamiTakeBackCard(this.cardId, this.meldId);

  final String cardId;
  final String meldId;

  @override
  String get type => 'takeBackCard';

  @override
  Map<String, Object?> get data => {'card': cardId, 'meld': meldId};
}

final class RamiMoveCard extends RamiAction {
  const RamiMoveCard(this.cardId, this.fromMeldId, this.toMeldId);

  final String cardId;
  final String fromMeldId;
  final String toMeldId;

  @override
  String get type => 'move';

  @override
  Map<String, Object?> get data =>
      {'card': cardId, 'from': fromMeldId, 'to': toMeldId};
}

final class RamiTakeJoker extends RamiAction {
  const RamiTakeJoker(this.cardId, this.meldId);

  final String cardId;
  final String meldId;

  @override
  String get type => 'takeJoker';

  @override
  Map<String, Object?> get data => {'card': cardId, 'meld': meldId};
}

final class RamiDiscard extends RamiAction {
  const RamiDiscard(this.cardId);

  final String cardId;

  @override
  String get type => 'discard';

  @override
  Map<String, Object?> get data => {'card': cardId};
}

final class RamiNextRound extends RamiAction {
  const RamiNextRound();

  @override
  String get type => 'nextRound';
}

/// Applique [action] pour le joueur dont c'est le tour. Une action refusée renvoie
/// [state] tel quel (identical). [random] ne sert qu'aux donnes et au recyclage.
RamiState applyRamiAction(
  RamiState state,
  RamiAction action, [
  RandomDouble? random,
]) =>
    switch (action) {
      RamiDraw() => drawStock(state, random),
      RamiTakeDiscard() => drawDiscard(state),
      RamiReturnTaken() => returnTaken(state),
      RamiPose(:final cardIds) => poseMeld(state, cardIds),
      RamiCancel() => cancelStaged(state),
      RamiLayOff(:final cardId, :final meldId, :final left) =>
        layOff(state, cardId, meldId, left: left),
      RamiTakeBack(:final meldId) => takeBackMeld(state, meldId),
      RamiTakeBackCard(:final cardId, :final meldId) =>
        takeBackFromMeld(state, cardId, meldId),
      RamiMoveCard(:final cardId, :final fromMeldId, :final toMeldId) =>
        moveBetweenMelds(state, cardId, fromMeldId, toMeldId),
      RamiTakeJoker(:final cardId, :final meldId) =>
        takeJoker(state, cardId, meldId),
      RamiDiscard(:final cardId) => discardCard(state, cardId),
      RamiNextRound() => nextRound(state, random),
    };

const _dealDraw = 0;
const _recycleDraw = 1;

/// Partie en ligne : première donne tirée de la graine commune.
RamiState newSeededMatch(
  int seed, {
  int players = 4,
  int targetScore = 100,
  int? rounds,
}) =>
    newMatchFor(
      players: players,
      targetScore: targetScore,
      rounds: rounds,
      random: seededRandom(seed, const [1, _dealDraw]),
    );

/// [applyRamiAction] avec l'aléa tiré de la graine de la partie. Le tirage ne dépend
/// que de la manche et du nombre de recyclages, pas du nombre d'actions jouées.
RamiState applySeededRamiAction(RamiState state, RamiAction action, int seed) =>
    applyRamiAction(
      state,
      action,
      action is RamiNextRound
          ? seededRandom(seed, [state.round + 1, _dealDraw])
          : seededRandom(seed, [state.round, _recycleDraw, state.recycles]),
    );
