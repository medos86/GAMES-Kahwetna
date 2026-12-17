// Création et adhésion aux salles du mode en ligne, avec débit de 10 pièces (issue #1905).
//
// Le client ne peut plus écrire dans rooms (règles Firestore) : ces fonctions, qui
// utilisent l'Admin SDK, sont le seul chemin. Chaque entrée débite le joueur et crée la
// salle (ou ajoute le joueur) dans la même transaction : pas de salle sans paiement.
// Miroir de lib/core/multiplayer/room_service.dart (decideJoin) et room_data.dart.

const { debitEntry, WalletError } = require('./wallet');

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

/// Crée la salle si le code est libre et débite le créateur. Renvoie { outcome: 'created' | 'taken' }.
async function createRoomPaid(db, { code, uid, playerId, name, now, createdAt }) {
  const roomRef = db.collection('rooms').doc(code);
  const walletRef = db.collection('wallets').doc(uid);
  const entryRef = db.collection('entries').doc(`${code}_${uid}`);
  return db.runTransaction(async (tx) => {
    const [room, wallet] = await Promise.all([tx.get(roomRef), tx.get(walletRef)]);
    if (room.exists) return { outcome: 'taken' };
    const { next, balance } = debitEntry(wallet.exists ? wallet.data() : null, now);
    tx.set(walletRef, next);
    // Écrasé volontairement : un ancien paiement pour un code réutilisé ne vaut pas pour cette salle.
    tx.set(entryRef, { uid, roomId: code, createdAt: now });
    tx.set(roomRef, {
      players: [uid],
      playerIds: [playerId],
      names: [name],
      status: 'waiting',
      createdAt,
    });
    return { outcome: 'created', balance };
  });
}

/// Rejoint une salle à une place libre et débite le joueur, sauf s'il y est déjà.
/// Renvoie { outcome: 'joined' | 'rejoined' | 'full' | 'notFound', balance? }.
/// Solde insuffisant : WalletError (failed-precondition), et rien n'est écrit.
async function joinRoomPaid(db, { code, uid, playerId, name, now }) {
  const roomRef = db.collection('rooms').doc(code);
  const walletRef = db.collection('wallets').doc(uid);
  const entryRef = db.collection('entries').doc(`${code}_${uid}`);
  return db.runTransaction(async (tx) => {
    const room = await tx.get(roomRef);
    const data = room.exists ? room.data() : null;
    const players = data ? data.players ?? [] : null;
    const decision = decideJoin(players, uid);
    if (decision !== 'joined') return { outcome: decision };

    const wallet = await tx.get(walletRef);
    const { next, balance } = debitEntry(wallet.exists ? wallet.data() : null, now);
    tx.set(walletRef, next);
    tx.set(entryRef, { uid, roomId: code, createdAt: now });
    tx.update(roomRef, {
      players: [...players, uid],
      playerIds: [...(data.playerIds ?? []), playerId],
      names: [...(data.names ?? []), name],
      status: 'playing',
    });
    return { outcome: 'joined', balance };
  });
}

module.exports = {
  ROOM_PLAYER_COUNT,
  normalizeRoomCode,
  isValidRoomCode,
  decideJoin,
  createRoomPaid,
  joinRoomPaid,
  WalletError,
};
