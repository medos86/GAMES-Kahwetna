// Nettoyage des salles (issues #1883, #1920, #1940), toutes les 6 heures.
//
// - waiting : créée depuis plus de 10 min (invitation sans réponse) ;
// - finished : terminée depuis plus d'1 h ;
// - playing : créée depuis plus de 24 h (le client n'écrit jamais la fin d'une partie).
// Suppression récursive (coups, mains, donne, accords). La RTDB, présence comprise, est
// effacée par syncRtdbRoomAccess quand le document disparaît (rtdb_access.js).
// Les anciennes salles sans createdAt ne sont pas ciblables par requête.
// Index (status, createdAt) : firestore.indexes.json.

const STALE_AFTER_MS = 10 * 60 * 1000;
const FINISHED_AFTER_MS = 60 * 60 * 1000;
const PLAYING_AFTER_MS = 24 * 60 * 60 * 1000;

/// Seuil de création en dessous duquel une salle est trop ancienne.
function staleCutoffMs(now, maxAgeMs = STALE_AFTER_MS) {
  return now - maxAgeMs;
}

/// Même règle que la requête Firestore, appliquée à une salle : utile pour les tests.
function isStaleAt(createdAtMs, cutoffMs) {
  return createdAtMs != null && createdAtMs < cutoffMs;
}

/// Ids des salles à supprimer. [toTimestamp] convertit des millisecondes pour la requête.
async function findStaleRoomIds(db, now, toTimestamp) {
  const older = (status, maxAgeMs) =>
    db
      .collection('rooms')
      .where('status', '==', status)
      .where('createdAt', '<', toTimestamp(staleCutoffMs(now, maxAgeMs)))
      .get();
  const [waiting, playing, finished] = await Promise.all([
    older('waiting', STALE_AFTER_MS),
    older('playing', PLAYING_AFTER_MS),
    older('finished', FINISHED_AFTER_MS),
  ]);
  // Fin connue (forfait) : l'heure compte à partir de la fin, pas de la création.
  const endedLongAgo = finished.docs.filter((doc) => {
    const endedAt = doc.data().forfeit?.at;
    return !endedAt || endedAt.toMillis() < now - FINISHED_AFTER_MS;
  });
  return [...waiting.docs, ...playing.docs, ...endedLongAgo].map((doc) => doc.id);
}

/// Supprime les salles périmées avec leurs sous-collections. Renvoie leurs ids.
async function deleteStaleRooms(db, now, toTimestamp) {
  const ids = await findStaleRoomIds(db, now, toTimestamp);
  for (const id of ids) {
    await db.recursiveDelete(db.collection('rooms').doc(id));
  }
  return ids;
}

module.exports = {
  staleCutoffMs,
  isStaleAt,
  findStaleRoomIds,
  deleteStaleRooms,
  STALE_AFTER_MS,
  FINISHED_AFTER_MS,
  PLAYING_AFTER_MS,
};
