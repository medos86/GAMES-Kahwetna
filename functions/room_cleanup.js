// Suppression des salles abandonnées (issue #1883).
//
// Une salle créée pour une invitation reste « waiting » si l'ami n'accepte pas. La
// fonction planifiée (index.js) supprime celles qui attendent depuis plus de 10 minutes,
// ainsi que les anciennes salles sans date de création.

const STALE_AFTER_MS = 10 * 60 * 1000;

/// Identifiants des salles à supprimer. [rooms] : { id, status, createdAtMs } ;
/// createdAtMs vaut null pour une salle sans horodatage (ancienne salle).
function staleRoomIds(rooms, now, maxAgeMs = STALE_AFTER_MS) {
  return rooms
    .filter((room) => room.status === 'waiting')
    .filter((room) => room.createdAtMs == null || now - room.createdAtMs >= maxAgeMs)
    .map((room) => room.id);
}

module.exports = { staleRoomIds, STALE_AFTER_MS };
