// Tarifs des parties en ligne selon l'objectif (miroir de functions/pricing.js).
//
// Chkobba : 11 pts = 10 pièces, 21 pts = 20 pièces.
// Domino : 50 pts = 10 pièces, 100 pts = 20 pièces.
import 'wallet_state.dart';

const Map<String, Map<int, int>> kEntryPrices = {
  'chkobba': {11: 10, 21: 20},
  'domino': {50: 10, 100: 20},
  'coinche': {1000: 10, 2000: 20},
  // Rami : l'objectif est le nombre de manches.
  'rami': {3: 10, 5: 20},
};

/// Objectifs proposés pour un jeu, du plus court au plus long.
List<int> entryTargetsFor(String gameId) {
  final targets = kEntryPrices[gameId]?.keys.toList() ?? <int>[];
  targets.sort();
  return targets;
}

/// Coût d'une part (un joueur) pour un jeu et un objectif. Jeu inconnu : tarif par défaut.
int entrySeatCost(String gameId, int target) =>
    kEntryPrices[gameId]?[target] ?? kEntryCostCoins;

/// Montant affiché avant tout choix : l'invitant paie tout, à l'objectif par défaut du jeu.
/// Jeu sans objectif : tarif par défaut, sans lever d'erreur.
int entryDefaultPayerAmount(String gameId) {
  final targets = entryTargetsFor(gameId);
  if (targets.isEmpty) return kEntryCostCoins * 2;
  return entryPayerAmount(gameId, targets.first, payAll: true);
}

/// Montant débité à l'invitant : une part, ou deux s'il paie tout.
int entryPayerAmount(String gameId, int target, {required bool payAll}) {
  final seat = entrySeatCost(gameId, target);
  return payAll ? seat * 2 : seat;
}
