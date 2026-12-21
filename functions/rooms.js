// Création et adhésion aux salles du mode en ligne, avec débit de 10 pièces (issue #1905).
//
// Le client ne peut plus écrire dans rooms (règles Firestore) : ces fonctions, qui
// utilisent l'Admin SDK, sont le seul chemin. Chaque entrée débite le joueur et crée la
// salle (ou ajoute le joueur) dans la même transaction : pas de salle sans paiement.
// Miroir de lib/core/multiplayer/room_service.dart (decideJoin) et room_data.dart.

const { debitEntry, reserveEntry, WalletError, ledgerEntry, writeLedger, ENTRY_COST } = require('./wallet');
const { entryCostFor, defaultTargetFor } = require('./pricing');

const ROOM_PLAYER_COUNT = 2;
const ROOM_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const ROOM_CODE_MIN = 4;
const ROOM_CODE_MAX = 6;

/// Même règle que isValidRoomCode (Dart) : 4 à 6 caractères de l'alphabet, après normalisation.
function normalizeRoomCode(raw) {
  return String(raw ?? '').trim().toUpperCase();
}

function isValidRoomCode(raw) {
  const code = normalizeRoomCode(raw);
  if (code.length < ROOM_CODE_MIN || code.length > ROOM_CODE_MAX) return false;
  return [...code].every((char) => ROOM_CODE_ALPHABET.includes(char));
}

/// Même décision que decideJoin (Dart). [players] vaut null si la salle n'existe pas.
function decideJoin(players, uid) {
  if (players == null) return 'notFound';
  if (players.includes(uid)) return 'rejoined';
  if (players.length >= ROOM_PLAYER_COUNT) return 'full';
  return 'joined';
}

/// Crée la salle si le code est libre, après réservation de 10 pièces (issue #1915).
/// Rien n'est débité à l'envoi : le solde est seulement réservé pendant l'attente.
/// Renvoie { outcome: 'created', balance } ou { outcome: 'taken' }.
/// Jeux jouables en ligne (#2057). Ajouter un jeu = ajouter son identifiant ici.
const ONLINE_GAME_IDS = ['chkobba', 'domino'];
const isOnlineGameId = (id) => ONLINE_GAME_IDS.includes(id);

async function createRoomPaid(db, { code, uid, playerId, name, now, createdAt, gameId = 'chkobba', target = defaultTargetFor(gameId), payAll = false }) {
  // Coût selon l'objectif (11/21 Chkobba, 50/100 Domino). Objectif inconnu : PricingError.
  const cost = entryCostFor(gameId, target);
  // payAll : l'invitant paie les deux parts (issue « invitant paie tout »). Réservé dès l'envoi.
  const reserved = payAll ? cost * ROOM_PLAYER_COUNT : cost;
  const roomRef = db.collection('rooms').doc(code);
  const walletRef = db.collection('wallets').doc(uid);
  return db.runTransaction(async (tx) => {
    const [room, wallet] = await Promise.all([tx.get(roomRef), tx.get(walletRef)]);
    if (room.exists) return { outcome: 'taken' };
    const { next, balance } = reserveEntry(wallet.exists ? wallet.data() : null, code, now, reserved);
    tx.set(walletRef, next);
    tx.set(roomRef, {
      players: [uid],
      playerIds: [playerId],
      names: [name],
      status: 'waiting',
      createdAt,
      gameId,
      target: Number(target),
      cost,
      payAll: payAll === true,
    });
    return { outcome: 'created', balance };
  });
}

/// Rejoint une salle à une place libre (issue #1916). Une seule transaction débite les deux joueurs :
/// l'ami qui rejoint, et l'expéditeur (players[0]) dont la réservation de cette salle est levée.
/// Renvoie { outcome: 'joined' | 'rejoined' | 'full' | 'notFound', balance? }.
/// Solde insuffisant de l'un des deux : WalletError, et rien n'est écrit.
async function joinRoomPaid(db, { code, uid, playerId, name, now }) {
  const roomRef = db.collection('rooms').doc(code);
  const friendRef = db.collection('wallets').doc(uid);
  return db.runTransaction(async (tx) => {
    const room = await tx.get(roomRef);
    const data = room.exists ? room.data() : null;
    const players = data ? data.players ?? [] : null;
    const decision = decideJoin(players, uid);
    if (decision !== 'joined') return { outcome: decision };

    const senderRef = db.collection('wallets').doc(players[0]);
    const [friendSnap, senderSnap] = await Promise.all([tx.get(friendRef), tx.get(senderRef)]);
    const cost = data.cost ?? ENTRY_COST;
    // Invitant qui paie tout : l'invité ne débite rien, l'expéditeur paie les deux parts.
    const payAll = data.payAll === true;
    const friendCost = payAll ? 0 : cost;
    const senderCost = payAll ? cost * ROOM_PLAYER_COUNT : cost;
    const friend = debitEntry(friendSnap.exists ? friendSnap.data() : null, now, undefined, friendCost);
    const sender = debitEntry(
      senderSnap.exists ? senderSnap.data() : null,
      now,
      "Ton ami n'a plus assez de pièces.",
      senderCost,
    );
    const senderHold = senderSnap.exists ? senderSnap.data().hold : null;

    tx.set(friendRef, friend.next);
    tx.set(senderRef, {
      ...sender.next,
      hold: senderHold?.roomId === code ? null : senderHold ?? null,
    });
    if (friendCost > 0) {
      writeLedger(db, tx, uid, ledgerEntry({ type: 'entry', amount: -friendCost, balance: friend.balance, now, roomId: code }));
    }
    writeLedger(db, tx, players[0], ledgerEntry({ type: 'entry', amount: -senderCost, balance: sender.balance, now, roomId: code }));
    tx.update(roomRef, {
      players: [...players, uid],
      playerIds: [...(data.playerIds ?? []), playerId],
      names: [...(data.names ?? []), name],
      status: 'playing',
    });
    return { outcome: 'joined', balance: friend.balance };
  });
}

/// Annule une salle en attente et libère la réservation de l'expéditeur (#1965).
/// Autorisé : un joueur de la salle, ou le destinataire d'une invitation vers cette salle.
/// Sans cela, un refus laissait la réservation active 60 s et l'expéditeur ne savait rien.
async function cancelRoomPaid(db, { code, uid }) {
  const roomRef = db.collection('rooms').doc(code);
  const invited = await db
    .collection('users')
    .doc(uid)
    .collection('invites')
    .where('roomId', '==', code)
    .limit(1)
    .get();
  const isInvitee = !invited.empty;
  return db.runTransaction(async (tx) => {
    const room = await tx.get(roomRef);
    if (!room.exists) return { outcome: 'notFound' };
    const players = room.data().players ?? [];
    if (!isInvitee && !players.includes(uid)) return { outcome: 'forbidden' };
    // Une partie déjà lancée n'est jamais supprimée par une annulation tardive (#1981).
    if (room.data().status !== 'waiting') return { outcome: 'started' };
    if (players.length > 0) {
      const senderRef = db.collection('wallets').doc(players[0]);
      const sender = await tx.get(senderRef);
      if (sender.exists && sender.data().hold?.roomId === code) {
        tx.set(senderRef, { ...sender.data(), hold: null });
      }
    }
    tx.delete(roomRef);
    return { outcome: 'cancelled' };
  });
}

/// Refus du destinataire (#1975) : la salle reste, marquée `declined`, pour que l'expéditeur
/// voie un refus explicite. La réservation de l'expéditeur est levée dans la même transaction.
/// Réservé au destinataire qui a encore son invitation vers cette salle, salle en attente.
/// Renvoie { outcome: 'declined' | 'forbidden' | 'notFound' | 'notWaiting' }.
async function declineRoomPaid(db, { code, uid }) {
  const roomRef = db.collection('rooms').doc(code);
  const invited = await db
    .collection('users')
    .doc(uid)
    .collection('invites')
    .where('roomId', '==', code)
    .limit(1)
    .get();
  if (invited.empty) return { outcome: 'forbidden' };
  return db.runTransaction(async (tx) => {
    const room = await tx.get(roomRef);
    if (!room.exists) return { outcome: 'notFound' };
    const data = room.data();
    const players = data.players ?? [];
    if (data.status !== 'waiting' || players.includes(uid)) return { outcome: 'notWaiting' };
    if (players.length > 0) {
      const senderRef = db.collection('wallets').doc(players[0]);
      const sender = await tx.get(senderRef);
      if (sender.exists && sender.data().hold?.roomId === code) {
        tx.set(senderRef, { ...sender.data(), hold: null });
      }
    }
    tx.update(roomRef, { declined: true });
    return { outcome: 'declined' };
  });
}

/// Lève les réservations qui pointent vers des salles supprimées (#1979).
/// Appelée par le nettoyage planifié : sans cela, une salle supprimée laisse
/// une réservation jusqu'à son expiration. Chaque écriture est une transaction
/// qui ne touche que les réservations encore liées à cette salle.
async function releaseHoldsForRooms(db, roomIds) {
  let released = 0;
  for (const roomId of roomIds) {
    const snap = await db.collection('wallets').where('hold.roomId', '==', roomId).get();
    for (const doc of snap.docs) {
      const walletRef = db.collection('wallets').doc(doc.id);
      await db.runTransaction(async (tx) => {
        const wallet = await tx.get(walletRef);
        if (wallet.exists && wallet.data().hold?.roomId === roomId) {
          tx.set(walletRef, { ...wallet.data(), hold: null });
          released++;
        }
      });
    }
  }
  return released;
}

module.exports = {
  releaseHoldsForRooms,
  cancelRoomPaid,
  declineRoomPaid,
  ROOM_PLAYER_COUNT,
  normalizeRoomCode,
  isValidRoomCode,
  decideJoin,
  createRoomPaid,
  joinRoomPaid,
  ONLINE_GAME_IDS,
  isOnlineGameId,
  WalletError,
};
