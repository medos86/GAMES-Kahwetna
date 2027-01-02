// Réglages d'une table en ligne à plusieurs (#2363), écrits dans la salle par l'hôte
// au lancement. Dart pur.
import '../../game/common.dart';
import 'online_game.dart';

class OnlineTableConfig {
  OnlineTableConfig({
    required this.gameId,
    required this.seed,
    required List<String?> players,
    required this.hostId,
    this.botLevel = AiLevel.moyen,
    this.target = 1000,
    this.rounds,
  }) : players = List.unmodifiable(players) {
    final counts = kGameSeatCounts[gameId];
    if (counts == null || !counts.contains(players.length)) {
      throw FormatException('table de $gameId à ${players.length} places');
    }
    if (!players.contains(hostId)) {
      throw const FormatException('l\'hôte doit être à la table');
    }
  }

  /// Lève [FormatException] si les réglages reçus ne sont pas valides.
  factory OnlineTableConfig.fromJson(Map<String, dynamic> json) {
    final gameId = json['game'];
    final seed = json['seed'];
    final players = json['players'];
    final hostId = json['hostId'];
    final level = AiLevel.values.asNameMap()[json['botLevel']];
    final target = json['target'];
    final rounds = json['rounds'];
    if (gameId is! String ||
        seed is! int ||
        seed < 0 ||
        players is! List ||
        !players.every((p) => p is String) ||
        hostId is! String ||
        level == null ||
        target is! int ||
        (rounds != null && rounds is! int)) {
      throw FormatException('réglages de table mal formés : $json');
    }
    return OnlineTableConfig(
      gameId: gameId,
      seed: seed,
      players: [for (final p in players) p == '' ? null : p as String],
      hostId: hostId,
      botLevel: level,
      target: target,
      rounds: rounds as int?,
    );
  }

  final String gameId;

  /// Graine des donnes, commune à tous les appareils.
  final int seed;

  /// Identifiant du joueur de chaque siège ; null pour un bot.
  final List<String?> players;

  final String hostId;

  /// Niveau de tous les bots. Leur caractère à la Coinche dépend du siège
  /// (coincheSeatProfiles).
  final AiLevel botLevel;

  /// Score cible (Coinche).
  final int target;

  /// Nombre de manches (Rami).
  final int? rounds;

  Map<String, dynamic> toJson() => {
        'game': gameId,
        'seed': seed,
        'players': [for (final p in players) p ?? ''],
        'hostId': hostId,
        'botLevel': botLevel.name,
        'target': target,
        if (rounds != null) 'rounds': rounds,
      };
}
