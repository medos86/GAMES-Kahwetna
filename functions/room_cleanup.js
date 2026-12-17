// Suppression des salles abandonnées (issue #1883), requête ciblée (issue #1920).
//
// Une salle créée pour une invitation reste « waiting » si l'ami n'accepte pas. La
// fonction planifiée (index.js) supprime celles qui attendent depuis plus de 10 minutes.
// La requête filtre côté Firestore (status == waiting, createdAt < seuil) : on ne lit que
// les salles à supprimer, au lieu de toutes les salles en attente. Index : firestore.indexes.json.
//
// Les anciennes salles sans createdAt ne sont pas ciblables par requête : elles expirent seules.

const STALE_AFTER_MS = 10 * 60 * 1000;

/// Seuil de création en dessous duquel une salle en attente est abandonnée.
function staleCutoffMs(now, maxAgeMs = STALE_AFTER_MS) {
  return now - maxAgeMs;
}

/// Même règle que la requête Firestore, appliquée à une salle : utile pour les tests.
function isStaleAt(createdAtMs, cutoffMs) {
  return createdAtMs != null && createdAtMs < cutoffMs;
}

module.exports = { staleCutoffMs, isStaleAt, STALE_AFTER_MS };
