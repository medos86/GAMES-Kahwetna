// Création et adhésion aux salles du mode en ligne, avec débit de 10 pièces (issue #1905).
//
// Le client ne peut plus écrire dans rooms (règles Firestore) : ces fonctions, qui
// utilisent l'Admin SDK, sont le seul chemin. Chaque entrée débite le joueur et crée la
// salle (ou ajoute le joueur) dans la même transaction : pas de salle sans paiement.
// Miroir de lib/core/multiplayer/room_service.dart (decideJoin) et room_data.dart.

const { debitEntry, reserveEntry, WalletError, ledgerEntry, writeLedger, ENTRY_COST } = require('./wallet');
const { entryCostFor, defaultTargetFor } = require('./pricing');
const { joinLobby, leaveLobby } = require('./lobby');
const { defaultCapacity, isValidSeating, expectedHumans, seatsOf, freeSeat } = require('./seats');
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
function decideJoin(players, uid, humans = 2) {
  if (players == null) return 'notFound';
  if (players.includes(uid)) return 'rejoined';
  if (players.length >= humans) return 'full';
  return 'joined';
}

/// Crée la salle si le code est libre, après réservation de 10 pièces (issue #1915).
/// Rien n'est débité à l'envoi : le solde est seulement réservé pendant l'attente.
/// Renvoie { outcome: 'created', balance } ou { outcome: 'taken' }.
/// Jeux jouables en ligne (#2057). Ajouter un jeu = ajouter son identifiant ici.
const ONLINE_GAME_IDS = ['chkobba', 'domino'];
const isOnlineGameId = (id) => ONLINE_GAME_IDS.includes(id);

async function createRoomPaid(db, { code, uid, playerId, name, now, createdAt, gameId = 'chkobba', target = defaultTargetFor(gameId), payAll = false, capacity = defaultCapacity(gameId), humans = capacity }) {
  if (!isValidSeating(gameId, capacity, humans)) {
    throw new WalletError('invalid-argument', 'Nombre de places invalide pour ce jeu');
  }
  // Coût selon l'objectif (11/21 Chkobba, 50/100 Domino). Objectif inconnu : PricingError.
  const cost = entryCostFor(gameId, target);
  // payAll : l'invitant paie la part de chaque humain (les bots sont gratuits). Réservé dès l'envoi.
  const reserved = payAll ? cost * humans : cost;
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
      capacity,
      humans,
      seats: { [uid]: 0 },
    });
    return { outcome: 'created', balance };
  });
}

/// Rejoint une salle à une place libre (issues #1916, #2359). Tant que des humains manquent,
/// le joueur est ajouté sans débit. L'arrivée du dernier débite tout le monde dans une seule
/// transaction et lève la réservation de l'expéditeur (players[0]).
/// Renvoie { outcome: 'joined' | 'rejoined' | 'full' | 'notFound', seat?, balance? }.
/// Solde insuffisant de l'un des joueurs : WalletError, et rien n'est écrit.
async function joinRoomPaid(db, { code, uid, playerId, name, now, lobby = false }) {
  const roomRef = db.collection('rooms').doc(code);
  // Salon à plusieurs : les anciennes versions de l'app ne savent pas le jouer.
  if ((await isLobbyRoom(roomRef))) {
    return lobby ? joinLobby(db, { code, uid, playerId, name, now }) : { outcome: 'notFound' };
  }
  return db.runTransaction(async (tx) => {
    const room = await tx.get(roomRef);
    const data = room.exists ? room.data() : null;
    const players = data ? data.players ?? [] : null;
    const humans = expectedHumans(data);
    let decision = decideJoin(players, uid, humans);
    // Une partie lancée ou terminée n'accepte plus personne.
    if (decision === 'joined' && (data.status ?? 'waiting') !== 'waiting') decision = 'full';
    if (decision === 'rejoined') return { outcome: decision, seat: seatsOf(data)[uid] };
    if (decision !== 'joined') return { outcome: decision };

    const seats = seatsOf(data);
    const seat = freeSeat(seats, data.capacity ?? humans);
    const everyone = [...players, uid];
    const complete = everyone.length >= humans;
    const cost = data.cost ?? ENTRY_COST;
    // Invitant qui paie tout : les invités ne débitent rien.
    const payAll = data.payAll === true;
    const dueBy = (player) => {
      if (!payAll) return cost;
      return player === players[0] ? cost * humans : 0;
    };
    const payers = complete ? everyone : [uid];
    const wallets = await Promise.all(
      payers.map((player) => tx.get(db.collection('wallets').doc(player))),
    );
    // Tous les débits sont calculés avant la première écriture.
    const debits = payers.map((player, index) => {
      const current = wallets[index].exists ? wallets[index].data() : null;
      const message = player === uid ? undefined : "Un des joueurs n'a plus assez de pièces.";
      const hostMessage = player === players[0] ? "Ton ami n'a plus assez de pièces." : message;
      return { player, current, due: dueBy(player), ...debitEntry(current, now, hostMessage, dueBy(player)) };
    });
    const balance = debits.find((debit) => debit.player === uid).current?.balance ?? 0;

    if (complete) {
      for (const { player, current, due, next, balance: left } of debits) {
        const hold = current?.hold;
        tx.set(db.collection('wallets').doc(player), {
          ...next,
          ...(hold !== undefined && { hold: hold?.roomId === code ? null : hold }),
        });
        if (due > 0) {
          writeLedger(db, tx, player, ledgerEntry({ type: 'entry', amount: -due, balance: left, now, roomId: code }));
        }
      }
    }
    tx.update(roomRef, {
      players: everyone,
      playerIds: [...(data.playerIds ?? []), playerId],
      names: [...(data.names ?? []), name],
      seats: { ...seats, [uid]: seat },
      status: complete ? 'playing' : 'waiting',
    });
    return { outcome: 'joined', seat, balance: complete ? balance - dueBy(uid) : balance };
  });
}

/// Vrai pour un salon à plusieurs. Le type d'une salle ne change jamais.
async function isLobbyRoom(roomRef) {
  const room = await roomRef.get();
  return room.exists && room.data().lobby === true;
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
  if (await isLobbyRoom(roomRef)) {
    const room = await roomRef.get();
    const member = (room.data()?.players ?? []).includes(uid);
    return member || isInvitee ? leaveLobby(db, { code, uid }) : { outcome: 'forbidden' };
  }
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
  // Un refus ne détruit pas le salon.
  if (await isLobbyRoom(roomRef)) return leaveLobby(db, { code, uid });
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
  normalizeRoomCode,
  isValidRoomCode,
  decideJoin,
  createRoomPaid,
  joinRoomPaid,
  ONLINE_GAME_IDS,
  isOnlineGameId,
  WalletError,
};
