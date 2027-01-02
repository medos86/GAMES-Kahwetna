// Forfait Chkobba quand un joueur quitte une partie en ligne (issue #1688).
//
// Le client écrit presence/{salle}/{uid} = "online", et le serveur RTDB le passe à
// "offline" à la coupure (onDisconnect), ou le client écrit "left" en quittant (#2034).
// Cette fonction lit ce passage, attend la fenêtre de reconnexion (aucune si "left"),
// puis déclare le forfait si le joueur n'est pas revenu
// et si l'adversaire est encore présent. Même règle que lib/core/multiplayer/forfeit.dart.

const { onValueWritten } = require('firebase-functions/v2/database');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { initializeApp } = require('firebase-admin/app');
const { getDatabase } = require('firebase-admin/database');
const { getFirestore, FieldValue, Timestamp } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { getMessaging } = require('firebase-admin/messaging');
const { onDocumentCreated, onDocumentDeleted, onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { deleteAccountData } = require('./account');
const { consumeInTransaction, RateLimitError } = require('./rate_limit');
const { deleteStaleRooms } = require('./room_cleanup');
const { deleteExpiredData } = require('./expiry');
const { verifySsvQuery } = require('./ssv');
const wallet = require('./wallet');
const rooms = require('./rooms');
const lobby = require('./lobby');
const { notifyInvitee, notifyInviteClosed } = require('./invite_push');
const { isGone, reconnectWaitMs } = require('./forfeit_rules');
const { rtdbAccessPlan } = require('./rtdb_access');

initializeApp();

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

exports.forfeitOnDisconnect = onValueWritten(
  {
    ref: '/presence/{room}/{uid}',
    region: 'europe-west1',
  },
  async (event) => {
    const after = event.data.after.val();
    if (!isGone(after)) return null;

    const { room, uid: leaver } = event.params;
    // Sortie volontaire ('left') : forfait immédiat ; coupure ('offline') : fenêtre de reconnexion.
    await wait(reconnectWaitMs(after));

    const db = getDatabase();
    const stillGone = (await db.ref(`presence/${room}/${leaver}`).get()).val();
    if (!isGone(stillGone)) return null; // reconnecté à temps

    const roomRef = getFirestore().collection('rooms').doc(room);
    return getFirestore().runTransaction(async (tx) => {
      const snap = await tx.get(roomRef);
      if (!snap.exists) return null;
      const data = snap.data();
      if (data.status !== 'playing' || data.forfeit) return null;

      const opponent = (data.players || []).find((id) => id !== leaver);
      if (!opponent) return null;

      // Les deux joueurs hors ligne : pas de gagnant, la salle reste en l'état.
      const opponentPresence = (await db.ref(`presence/${room}/${opponent}`).get()).val();
      if (isGone(opponentPresence)) return null;

      tx.update(roomRef, {
        status: 'finished',
        forfeit: {
          winnerUid: opponent,
          loserUid: leaver,
          at: FieldValue.serverTimestamp(),
        },
      });
      return null;
    });
  },
);

// Suppression du compte depuis l'app (issue #1743) : efface les données liées au
// uid, puis le compte Firebase Auth. Le client se déconnecte ensuite.
exports.deleteAccount = onCall({ region: 'europe-west1' }, async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Connexion requise');
  }
  const uid = request.auth.uid;
  await deleteAccountData(getFirestore(), uid);
  await getAuth().deleteUser(uid);
  return { deleted: true };
});

// Limitation de débit des actions d'ami (issue #1740). Le client appelle cette fonction
// avant une saisie de code ou une invitation ; le compteur vit côté serveur (rateLimits,
// fermé au client par les règles).
exports.checkFriendAction = onCall({ region: 'europe-west1' }, async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Connexion requise');
  }
  const action = request.data?.action;
  try {
    const remaining = await consumeInTransaction(getFirestore(), request.auth.uid, action);
    return { remaining };
  } catch (err) {
    if (err instanceof RateLimitError) {
      throw new HttpsError('resource-exhausted', err.message);
    }
    throw err;
  }
});

// Supprime les salles périmées (issues #1883, #1940). Passe admin : les règles
// Firestore ne s'appliquent pas, la suppression n'est donc pas bloquée.
exports.cleanupStaleRooms = onSchedule(
  { schedule: 'every 6 hours', region: 'europe-west1', timeoutSeconds: 540 },
  async () => {
    const db = getFirestore();
    const toTimestamp = (ms) => Timestamp.fromMillis(ms);
    const ids = await deleteStaleRooms(db, Date.now(), toTimestamp);
    // Les réservations pointant vers ces salles sont levées aussi (#1979).
    await rooms.releaseHoldsForRooms(db, ids);
    // Invitations, demandes d'ami, débits, pubs et réservations expirés (#1941).
    await deleteExpiredData(db, Date.now(), toTimestamp);
  },
);

// Callback SSV AdMob : seule la vidéo « wallet_coins » crédite le portefeuille.
// La vidéo « ad_free » est validée mais ne crée aucune écriture de pièces.
const SSV_KEYS_URL = 'https://gstatic.com/admob/reward/verifier-keys.json';
const SSV_KEYS_TTL_MS = 24 * 60 * 60 * 1000; // Google fait tourner les clés : pas plus de 24 h.
let ssvKeysCache = { at: 0, keys: [] };

async function ssvKeys(now = Date.now()) {
  if (now - ssvKeysCache.at < SSV_KEYS_TTL_MS && ssvKeysCache.keys.length) return ssvKeysCache.keys;
  const res = await fetch(SSV_KEYS_URL);
  if (!res.ok) throw new Error(`Clés SSV indisponibles : ${res.status}`);
  const body = await res.json();
  ssvKeysCache = { at: now, keys: body.keys };
  return ssvKeysCache.keys;
}

exports.adRewardCallback = onRequest({ region: 'europe-west1' }, async (req, res) => {
  const rawQuery = req.originalUrl.split('?')[1] ?? '';
  const keys = await ssvKeys().catch(() => null);
  if (!keys) {
    res.status(503).send('verifier-keys indisponibles');
    return;
  }
  const params = verifySsvQuery(rawQuery, keys);
  if (!params) {
    res.status(403).send('signature invalide');
    return;
  }
  if (!params.user_id || !params.transaction_id) {
    res.status(400).send('user_id ou transaction_id manquant');
    return;
  }
  try {
    const result = await wallet.processAdReward(getFirestore(), params);
    res.status(200).json(result);
  } catch (err) {
    if (err instanceof wallet.WalletError) {
      res.status(429).send(err.message);
      return;
    }
    throw err;
  }
});


// Création et adhésion aux salles, avec débit de 10 pièces (issues #1892, #1905).
// Le client n'écrit plus dans rooms : ces deux fonctions sont le seul chemin.
function requireRoomArgs(request) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Connexion requise');
  const { code, playerId, name } = request.data ?? {};
  if (!rooms.isValidRoomCode(code)) throw new HttpsError('invalid-argument', 'Code de salle invalide');
  if (typeof playerId !== 'string' || !playerId) {
    throw new HttpsError('invalid-argument', 'Identifiant de joueur manquant');
  }
  return {
    uid: request.auth.uid,
    code: rooms.normalizeRoomCode(code),
    playerId,
    name: typeof name === 'string' ? name.slice(0, 30) : '',
  };
}

function asHttpsError(err) {
  if (err instanceof wallet.WalletError) return new HttpsError(err.code, err.message);
  if (err instanceof require('./pricing').PricingError) return new HttpsError('invalid-argument', err.message);
  return err;
}

exports.createRoomPaid = onCall({ region: 'europe-west1' }, async (request) => {
  const args = requireRoomArgs(request);
  const gameId = request.data?.gameId ?? 'chkobba';
  if (!rooms.isOnlineGameId(gameId) && !lobby.isLobbyGameId(gameId)) throw new HttpsError('invalid-argument', 'Jeu inconnu');
  const target = request.data?.target ?? require('./pricing').defaultTargetFor(gameId);
  try {
    if (lobby.isLobbyGameId(gameId)) {
      return await lobby.createLobby(getFirestore(), {
        ...args,
        gameId,
        target,
        payAll: request.data?.payAll === true,
        ...seatingArgs(request.data),
        ...(request.data?.botLevel !== undefined && { botLevel: request.data.botLevel }),
        now: Date.now(),
        createdAt: FieldValue.serverTimestamp(),
      });
    }
    return await rooms.createRoomPaid(getFirestore(), {
      ...args,
      gameId,
      target,
      payAll: request.data?.payAll === true,
      ...seatingArgs(request.data),
      now: Date.now(),
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch (err) {
    throw asHttpsError(err);
  }
});

/// Places demandées à la création (#2359). Absentes (anciens clients) : valeurs par défaut.
function seatingArgs(data) {
  const args = {};
  if (data?.capacity !== undefined) args.capacity = Number(data.capacity);
  if (data?.humans !== undefined) args.humans = Number(data.humans);
  return args;
}

exports.cancelRoomPaid = onCall({ region: 'europe-west1' }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Connexion requise');
  const code = rooms.normalizeRoomCode(request.data?.code);
  if (!rooms.isValidRoomCode(code)) throw new HttpsError('invalid-argument', 'Code de salle invalide');
  return rooms.cancelRoomPaid(getFirestore(), { code, uid: request.auth.uid });
});

// Refus par le destinataire (#1975) : la salle reste marquée `declined` pour l'expéditeur.
exports.declineRoomPaid = onCall({ region: 'europe-west1' }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Connexion requise');
  const code = rooms.normalizeRoomCode(request.data?.code);
  if (!rooms.isValidRoomCode(code)) throw new HttpsError('invalid-argument', 'Code de salle invalide');
  return rooms.declineRoomPaid(getFirestore(), { code, uid: request.auth.uid });
});

exports.joinRoomPaid = onCall({ region: 'europe-west1' }, async (request) => {
  const args = requireRoomArgs(request);
  try {
    return await rooms.joinRoomPaid(getFirestore(), {
      ...args,
      lobby: request.data?.lobby === true,
      now: Date.now(),
    });
  } catch (err) {
    throw asHttpsError(err);
  }
});

// Salon à plusieurs (#2364) : placement des joueurs et lancement par l'hôte.
function requireCode(request) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Connexion requise');
  const code = rooms.normalizeRoomCode(request.data?.code);
  if (!rooms.isValidRoomCode(code)) throw new HttpsError('invalid-argument', 'Code de salle invalide');
  return { code, uid: request.auth.uid };
}

exports.setLobbySeat = onCall({ region: 'europe-west1' }, async (request) => {
  return lobby.setLobbySeat(getFirestore(), {
    ...requireCode(request),
    player: String(request.data?.player ?? ''),
    seat: request.data?.seat,
  });
});

exports.launchLobby = onCall({ region: 'europe-west1' }, async (request) => {
  const args = requireCode(request);
  try {
    return await lobby.launchLobby(getFirestore(), {
      ...args,
      bots: request.data?.bots === true,
      now: Date.now(),
    });
  } catch (err) {
    throw asHttpsError(err);
  }
});

// Notification push au destinataire d'une invitation (issue #1985). Erreurs journalisées, pas relancées.
exports.notifyInviteCreated = onDocumentCreated(
  { document: 'users/{uid}/invites/{inviteId}', region: 'europe-west1' },
  async (event) => {
    const { uid, inviteId } = event.params;
    // Le jeu de l'invitation sert au titre de la notification (#2133).
    const game = event.data?.data()?.game;
    try {
      await notifyInvitee({ db: getFirestore(), messaging: getMessaging(), uid, inviteId, game });
    } catch (err) {
      console.error('notifyInviteCreated', uid, inviteId, err);
    }
  },
);

// Retrait de la notification quand l'invitation disparaît (acceptée, refusée, expirée ou annulée).
exports.notifyInviteClosed = onDocumentDeleted(
  { document: 'users/{uid}/invites/{inviteId}', region: 'europe-west1' },
  async (event) => {
    const { uid, inviteId } = event.params;
    try {
      await notifyInviteClosed({ db: getFirestore(), messaging: getMessaging(), uid, inviteId });
    } catch (err) {
      console.error('notifyInviteClosed', uid, inviteId, err);
    }
  },
);

// Copie la liste des joueurs d'une salle dans RTDB (members/{salle}) pour que les règles
// de database.rules.json protègent coups et révélation (issue #2123). Efface tout si la salle disparaît.
exports.syncRtdbRoomAccess = onDocumentWritten(
  { document: 'rooms/{roomId}', region: 'europe-west1' },
  async (event) => {
    const roomData = event.data?.after?.data();
    const roomId = event.params.roomId;
    const db = getDatabase();
    await Promise.all(
      rtdbAccessPlan(roomId, roomData).map(({ path, value }) => db.ref(path).set(value)),
    );
  },
);
