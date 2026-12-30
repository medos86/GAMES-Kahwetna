// Accès aux coups et à la révélation en Realtime Database (issue #2123).
//
// Les règles RTDB ne peuvent pas lire Firestore : la liste des joueurs d'une salle est donc
// recopiée dans members/{salle}/{uid} = true par une Cloud Function (index.js), à chaque
// changement de la salle. Les règles de database.rules.json vérifient ensuite cette liste.
// Quand la salle disparaît, ses coups (Chkobba, Domino, format commun), sa révélation, sa donne, ses accords et sa présence (#1940) sont effacés avec elle.

/// Liste des membres d'une salle au format RTDB : { uid: true, ... }.
/// Ignore les valeurs qui ne sont pas des textes (une clé RTDB doit être une chaîne).
function membersPayload(players) {
  const payload = {};
  for (const uid of Array.isArray(players) ? players : []) {
    if (typeof uid === 'string' && uid.length > 0) payload[uid] = true;
  }
  return payload;
}

/// Écritures RTDB à faire quand la salle [roomId] change. [roomData] vaut undefined si la salle
/// est supprimée. Chaque écriture est { path, value } ; value null efface le nœud.
function rtdbAccessPlan(roomId, roomData) {
  if (!roomData) {
    return [
      { path: `members/${roomId}`, value: null },
      { path: `moves/${roomId}`, value: null },
      { path: `reveal/${roomId}`, value: null },
      { path: `domino_moves/${roomId}`, value: null },
      { path: `game_moves/${roomId}`, value: null },
      { path: `deal/${roomId}`, value: null },
      { path: `acks/${roomId}`, value: null },
      { path: `presence/${roomId}`, value: null },
    ];
  }
  return [{ path: `members/${roomId}`, value: membersPayload(roomData.players) }];
}

module.exports = { membersPayload, rtdbAccessPlan };
