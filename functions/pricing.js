// Tarifs des parties en ligne selon l'objectif choisi (issue : tarifs 11/21 et 50/100).
//
// Chkobba : 11 pts = 10 pièces, 21 pts = 20 pièces.
// Coinche : 1000 pts = 10 pièces, 2000 pts = 20 pièces.
// Rami : 3 manches = 10 pièces, 5 manches = 20 pièces.
// Domino : 50 pts = 10 pièces, 100 pts = 20 pièces.
// Un jeu absent de la table, ou un objectif inconnu, est refusé : pas de partie gratuite par erreur.

const PRICE_TABLE = {
  chkobba: { 11: 10, 21: 20 },
  domino: { 50: 10, 100: 20 },
  coinche: { 1000: 10, 2000: 20 },
  // Rami : l'objectif est le nombre de manches.
  rami: { 3: 10, 5: 20 },
};

class PricingError extends Error {
  constructor(message) {
    super(message);
    this.name = 'PricingError';
    this.code = 'invalid-argument';
  }
}

/// Coût en pièces d'une partie pour un jeu et un objectif donnés.
function entryCostFor(gameId, target) {
  const prices = PRICE_TABLE[gameId];
  if (!prices) throw new PricingError(`Jeu inconnu : ${gameId}`);
  const cost = prices[Number(target)];
  if (cost === undefined) throw new PricingError(`Objectif ${target} non proposé pour ${gameId}`);
  return cost;
}

/// Objectifs proposés pour un jeu, triés du plus court au plus long.
function targetsFor(gameId) {
  const prices = PRICE_TABLE[gameId];
  if (!prices) return [];
  return Object.keys(prices).map(Number).sort((a, b) => a - b);
}

/// Objectif par défaut d'un jeu quand le client n'en envoie pas (11 Chkobba, 50 Domino).
function defaultTargetFor(gameId) {
  const targets = targetsFor(gameId);
  if (targets.length === 0) throw new PricingError(`Jeu inconnu : ${gameId}`);
  return targets[0];
}

module.exports = { PRICE_TABLE, PricingError, entryCostFor, targetsFor, defaultTargetFor };
