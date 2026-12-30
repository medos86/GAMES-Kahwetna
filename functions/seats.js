// Nombre de places par jeu en ligne (#2359). Source unique côté serveur.
// Miroir de kGameSeatCounts (lib/core/multiplayer/online_game.dart), vérifié par seats.test.js.

const GAME_SEATS = {
  chkobba: [2],
  domino: [2],
  coinche: [4],
  rami: [2, 3, 4],
};

/// Places par défaut : la plus petite taille du jeu, 2 pour un jeu absent.
function defaultCapacity(gameId) {
  return GAME_SEATS[gameId]?.[0] ?? 2;
}

/// Vrai si [gameId] se joue à [capacity] places avec [humans] humains (au moins 2 en ligne).
function isValidSeating(gameId, capacity, humans) {
  return (GAME_SEATS[gameId] ?? []).includes(capacity) &&
    Number.isInteger(humans) && humans >= 2 && humans <= capacity;
}

/// Humains attendus dans une salle. Les salles sans champ sont à 2.
function expectedHumans(room) {
  return room?.humans ?? 2;
}

/// Sièges occupés { uid: siège }. Salle ancienne : l'ordre d'arrivée.
function seatsOf(room) {
  if (room?.seats) return room.seats;
  return Object.fromEntries((room?.players ?? []).map((uid, index) => [uid, index]));
}

/// Plus petit siège libre parmi [capacity].
function freeSeat(seats, capacity) {
  const taken = new Set(Object.values(seats));
  for (let seat = 0; seat < capacity; seat++) {
    if (!taken.has(seat)) return seat;
  }
  return null;
}

module.exports = { GAME_SEATS, defaultCapacity, isValidSeating, expectedHumans, seatsOf, freeSeat };
