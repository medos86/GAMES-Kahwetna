// Salon d'attente des parties à plusieurs (#2364) : Coinche et Rami.
//
// La salle reste en attente tant que l'hôte n'a pas lancé. Entrer ne débite rien : le
// prix est seulement réservé, et rendu à la sortie, au refus, à l'annulation ou à
// l'expiration. Le débit de tous les joueurs se fait au lancement, en une transaction.
const crypto = require('node:crypto');

const { debitEntry, reserveEntry, activeHold, ledgerEntry, writeLedger, WalletError } = require('./wallet');
const { entryCostFor, defaultTargetFor } = require('./pricing');
const { GAME_SEATS, seatsOf, freeSeat } = require('./seats');

const LOBBY_GAME_IDS = ['coinche', 'rami'];
const BOT_LEVELS = ['facile', 'moyen', 'difficile'];
/// Durée de la réservation d'un joueur au salon : celle d'une salle en attente.
const LOBBY_HOLD_MS = 10 * 60 * 1000;

const isLobbyGameId = (id) => LOBBY_GAME_IDS.includes(id);

/// Montant que [player] doit pour la salle, avec [humans] humains à table.
function dueFor(room, player, humans) {
  if (!room.payAll) return room.cost;
  return player === room.hostId ? room.cost * humans : 0;
}

/// Portefeuille avec la réservation de cette salle portée à [amount] (0 : levée).
function held(current, code, now, amount) {
  const hold = activeHold(current, now);
  const other = hold && hold.roomId !== code ? hold : null;
  if (amount === 0) {
    return { ...(current ?? { balance: 0, adsToday: 0, lastAdDate: null }), hold: other };
  }
  // La réservation de cette salle est remplacée, celle d'une autre refuse.
  const base = other ? current : { ...(current ?? { balance: 0, adsToday: 0, lastAdDate: null }), hold: null };
  const { next } = reserveEntry(base, code, now, amount);
  return { ...next, hold: { ...next.hold, until: now + LOBBY_HOLD_MS } };
}

async function createLobby(db, {
  code, uid, playerId, name, now, createdAt, gameId, target = defaultTargetFor(gameId),
  payAll = false, capacity = GAME_SEATS[gameId].at(-1), botLevel = 'moyen',
}) {
  if (!isLobbyGameId(gameId)) throw new WalletError('invalid-argument', 'Jeu sans salon');
  if (!GAME_SEATS[gameId].includes(capacity)) {
    throw new WalletError('invalid-argument', 'Nombre de places invalide pour ce jeu');
  }
  if (!BOT_LEVELS.includes(botLevel)) throw new WalletError('invalid-argument', 'Niveau de bot inconnu');
  const cost = entryCostFor(gameId, target);
  const roomRef = db.collection('rooms').doc(code);
  const walletRef = db.collection('wallets').doc(uid);
  return db.runTransaction(async (tx) => {
    const [room, wallet] = await Promise.all([tx.get(roomRef), tx.get(walletRef)]);
    if (room.exists) return { outcome: 'taken' };
    const current = wallet.exists ? wallet.data() : null;
    if (activeHold(current, now)) {
      throw new WalletError('already-exists', 'Une invitation est déjà en attente. Attends sa réponse.');
    }
    tx.set(walletRef, held(current, code, now, cost));
    tx.set(roomRef, {
      lobby: true,
      hostId: uid,
      players: [uid],
      playerIds: [playerId],
      names: [name],
      status: 'waiting',
      createdAt,
      gameId,
      target: Number(target),
      cost,
      payAll: payAll === true,
      capacity,
      humans: capacity,
      seats: { [uid]: 0 },
      botLevel,
      refused: [],
    });
    return { outcome: 'created', balance: current?.balance ?? 0 };
  });
}

/// Prend une place libre. Avec « je paie tout », c'est la réservation de l'hôte qui monte.
async function joinLobby(db, { code, uid, playerId, name, now }) {
  const roomRef = db.collection('rooms').doc(code);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(roomRef);
    if (!snap.exists) return { outcome: 'notFound' };
    const room = snap.data();
    const players = room.players ?? [];
    const seats = seatsOf(room);
    if (players.includes(uid)) return { outcome: 'rejoined', seat: seats[uid] };
    const seat = freeSeat(seats, room.capacity);
    if (room.status !== 'waiting' || seat === null) return { outcome: 'full' };
    const everyone = [...players, uid];
    const payer = room.payAll ? room.hostId : uid;
    const payerRef = db.collection('wallets').doc(payer);
    const wallet = await tx.get(payerRef);
    const current = wallet.exists ? wallet.data() : null;
    let next;
    try {
      next = held(current, code, now, dueFor(room, payer, everyone.length));
    } catch (err) {
      if (room.payAll && err instanceof WalletError) {
        throw new WalletError(err.code, "L'hôte n'a plus assez de pièces.");
      }
      throw err;
    }
    tx.set(payerRef, next);
    tx.update(roomRef, {
      players: everyone,
      playerIds: [...(room.playerIds ?? []), playerId],
      names: [...(room.names ?? []), name],
      seats: { ...seats, [uid]: seat },
      refused: (room.refused ?? []).filter((other) => other !== uid),
    });
    return { outcome: 'joined', seat, balance: room.payAll ? undefined : current.balance };
  });
}

/// Sortie du salon. L'hôte ferme la salle ; un autre joueur libère sa place et sa
/// réservation ; un invité qui n'était pas entré est noté comme ayant refusé.
async function leaveLobby(db, { code, uid, now = Date.now() }) {
  const roomRef = db.collection('rooms').doc(code);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(roomRef);
    if (!snap.exists) return { outcome: 'notFound' };
    const room = snap.data();
    if (room.status !== 'waiting') return { outcome: 'started' };
    const players = room.players ?? [];
    if (!players.includes(uid)) {
      tx.update(roomRef, { refused: [...new Set([...(room.refused ?? []), uid])] });
      return { outcome: 'declined' };
    }
    const host = uid === room.hostId;
    const released = host ? players : [uid];
    const left = players.filter((player) => player !== uid);
    if (!host && room.payAll) released.push(room.hostId);
    const wallets = await Promise.all(
      released.map((player) => tx.get(db.collection('wallets').doc(player))),
    );
    released.forEach((player, index) => {
      if (!wallets[index].exists) return;
      const current = wallets[index].data();
      if (current.hold?.roomId !== code) return;
      const stays = !host && player === room.hostId;
      const amount = stays ? dueFor(room, player, left.length) : 0;
      tx.set(db.collection('wallets').doc(player), {
        ...current,
        hold: amount === 0 ? null : { ...current.hold, amount },
      });
    });
    if (host) {
      tx.delete(roomRef);
      return { outcome: 'cancelled' };
    }
    const index = players.indexOf(uid);
    const without = (list) => (list ?? []).filter((_, i) => i !== index);
    const seats = { ...seatsOf(room) };
    delete seats[uid];
    tx.update(roomRef, {
      players: left,
      playerIds: without(room.playerIds),
      names: without(room.names),
      seats,
    });
    return { outcome: 'left' };
  });
}

/// L'hôte place un joueur (choix des équipes). Un siège occupé est échangé.
async function setLobbySeat(db, { code, uid, player, seat }) {
  const roomRef = db.collection('rooms').doc(code);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(roomRef);
    if (!snap.exists) return { outcome: 'notFound' };
    const room = snap.data();
    if (room.hostId !== uid || room.status !== 'waiting') return { outcome: 'forbidden' };
    const seats = { ...seatsOf(room) };
    if (!(player in seats) || !Number.isInteger(seat) || seat < 0 || seat >= room.capacity) {
      return { outcome: 'forbidden' };
    }
    const other = Object.keys(seats).find((id) => seats[id] === seat);
    if (other) seats[other] = seats[player];
    seats[player] = seat;
    tx.update(roomRef, { seats });
    return { outcome: 'moved' };
  });
}

const randomSeed = () => crypto.randomInt(0, 2 ** 47);

/// Lance la partie : les places vides deviennent des bots si [bots], puis tous les
/// paiements sont débités dans la même transaction. Rien n'est écrit si l'un échoue.
async function launchLobby(db, { code, uid, bots = false, now, seed = randomSeed() }) {
  const roomRef = db.collection('rooms').doc(code);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(roomRef);
    if (!snap.exists) return { outcome: 'notFound' };
    const room = snap.data();
    if (room.hostId !== uid) return { outcome: 'forbidden' };
    // Un second appel ne débite rien.
    if (room.status !== 'waiting') return { outcome: 'started' };
    const players = room.players ?? [];
    if (players.length < 2 || (!bots && players.length < room.capacity)) {
      return { outcome: 'missingPlayers' };
    }
    const payers = players.filter((player) => dueFor(room, player, players.length) > 0);
    const wallets = await Promise.all(
      payers.map((player) => tx.get(db.collection('wallets').doc(player))),
    );
    const debits = payers.map((player, index) => {
      const current = wallets[index].exists ? wallets[index].data() : null;
      const due = dueFor(room, player, players.length);
      const name = room.names?.[players.indexOf(player)] || 'Un joueur';
      const message = player === uid ? undefined : `${name} n'a plus assez de pièces.`;
      return { player, current, due, ...debitEntry(current, now, message, due) };
    });
    for (const { player, current, due, next, balance } of debits) {
      const hold = current?.hold;
      tx.set(db.collection('wallets').doc(player), {
        ...next,
        ...(hold !== undefined && { hold: hold?.roomId === code ? null : hold }),
      });
      writeLedger(db, tx, player, ledgerEntry({ type: 'entry', amount: -due, balance, now, roomId: code }));
    }
    const seats = seatsOf(room);
    const bySeat = Array.from({ length: room.capacity }, (_, seat) =>
      players.find((player) => seats[player] === seat) ?? '');
    tx.update(roomRef, {
      status: 'playing',
      humans: players.length,
      table: {
        game: room.gameId,
        seed,
        players: bySeat,
        hostId: uid,
        botLevel: room.botLevel,
        // Rami : l'objectif payé est le nombre de manches.
        target: room.gameId === 'rami' ? 100 : room.target,
        ...(room.gameId === 'rami' && { rounds: room.target }),
      },
    });
    return { outcome: 'launched' };
  });
}

module.exports = {
  LOBBY_GAME_IDS,
  LOBBY_HOLD_MS,
  isLobbyGameId,
  createLobby,
  joinLobby,
  leaveLobby,
  setLobbySeat,
  launchLobby,
};
