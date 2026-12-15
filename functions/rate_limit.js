// Limitation de débit des actions d'ami (issue #1740).
//
// Les règles Firestore ne savent pas compter les requêtes. Ce module compte côté
// serveur, par joueur et par action, dans une fenêtre glissante d'une heure :
// - tentatives de saisie de code d'ami (proposition : 10 par heure) ;
// - invitations envoyées (proposition : 20 par heure).
//
// Logique pure : le stockage est injecté (Firestore Admin en production, un faux
// dans les tests), pour vérifier exactement le comportement sans réseau.

const HOUR_MS = 60 * 60 * 1000;

const LIMITS = {
  friendCodeAttempt: 10,
  invite: 20,
};

/// Erreur renvoyée au client quand une limite est dépassée.
class RateLimitError extends Error {
  constructor(action, limit) {
    super(`Trop de tentatives : limite de ${limit} par heure atteinte. Réessaie plus tard.`);
    this.name = 'RateLimitError';
    this.code = 'resource-exhausted';
    this.action = action;
    this.limit = limit;
  }
}

/// Calcule l'état suivant pour une action, sans rien écrire. Lève RateLimitError si la
/// limite de la fenêtre courante est atteinte. Renvoie { next, remaining }.
function applyAction(current, action, now) {
  const limit = LIMITS[action];
  if (limit === undefined) throw new Error(`Action de limitation inconnue : ${action}`);

  // Fenêtre expirée (ou absente) : on repart de zéro.
  const expired = !current || now - current.windowStart >= HOUR_MS;
  const state = expired ? { count: 0, windowStart: now } : current;

  if (state.count >= limit) {
    throw new RateLimitError(action, limit);
  }

  const next = { count: state.count + 1, windowStart: state.windowStart };
  return { next, remaining: limit - next.count };
}

/// Enregistre une action pour [uid] et refuse si la limite de l'heure est atteinte.
/// [store] expose get(key) -> { count, windowStart } | null et set(key, value).
/// Renvoie le nombre d'actions restantes dans la fenêtre courante.
async function consumeAction(store, uid, action, now = Date.now()) {
  const key = `${uid}:${action}`;
  const { next, remaining } = applyAction(await store.get(key), action, now);
  await store.set(key, next);
  return remaining;
}

/// Même règle, dans une transaction Firestore : deux appels simultanés ne peuvent pas
/// dépasser la limite. Le document vit dans rateLimits/{uid}_{action}, illisible du client.
async function consumeInTransaction(db, uid, action, now = Date.now()) {
  const ref = db.collection('rateLimits').doc(`${uid}_${action}`);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const { next, remaining } = applyAction(snap.exists ? snap.data() : null, action, now);
    tx.set(ref, next);
    return remaining;
  });
}

module.exports = { applyAction, consumeAction, consumeInTransaction, RateLimitError, LIMITS, HOUR_MS };
