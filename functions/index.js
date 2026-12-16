// Forfait Chkobba quand un joueur quitte une partie en ligne (issue #1688).
//
// Le client écrit presence/{salle}/{uid} = "online", et le serveur RTDB le passe à
// "offline" à la coupure (onDisconnect). Cette fonction lit ce passage à "offline",
// attend la fenêtre de reconnexion, puis déclare le forfait si le joueur n'est pas revenu
// et si l'adversaire est encore présent. Même règle que lib/core/multiplayer/forfeit.dart.

const { onValueWritten } = require('firebase-functions/v2/database');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { initializeApp } = require('firebase-admin/app');
const { getDatabase } = require('firebase-admin/database');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { onCall, onRequest, HttpsError } = require('firebase-functions/v2/https');
const { deleteAccountData } = require('./account');
const { consumeInTransaction, RateLimitError } = require('./rate_limit');
const { staleRoomIds } = require('./room_cleanup');
const { verifySsvQuery } = require('./ssv');
const wallet = require('./wallet');

initializeApp();

// Fenêtre de reconnexion, alignée sur ReconnectPolicy (10 s) côté client, avec une marge.
const RECONNECT_WINDOW_MS = 15000;

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

exports.forfeitOnDisconnect = onValueWritten(
  {
    ref: '/presence/{room}/{uid}',
    region: 'europe-west1',
  },
  async (event) => {
    const after = event.data.after.val();
    if (after !== 'offline') return null;

    const { room, uid: leaver } = event.params;
    await wait(RECONNECT_WINDOW_MS);

    const db = getDatabase();
    const stillOffline = (await db.ref(`presence/${room}/${leaver}`).get()).val();
    if (stillOffline !== 'offline') return null; // reconnecté à temps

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
      if (opponentPresence === 'offline') return null;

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

// Supprime les salles abandonnées en attente (issue #1883). Passe admin : les règles
// Firestore ne s'appliquent pas, la suppression n'est donc pas bloquée.
exports.cleanupStaleRooms = onSchedule(
  { schedule: 'every 5 minutes', region: 'europe-west1' },
  async () => {
    const db = getFirestore();
    const snap = await db.collection('rooms').where('status', '==', 'waiting').get();
    const rooms = snap.docs.map((doc) => {
      const createdAt = doc.get('createdAt');
      return {
        id: doc.id,
        status: doc.get('status'),
        createdAtMs: createdAt ? createdAt.toMillis() : null,
      };
    });
    const ids = staleRoomIds(rooms, Date.now());
    // Un batch Firestore accepte au plus 500 écritures.
    for (let i = 0; i < ids.length; i += 400) {
      const batch = db.batch();
      ids.slice(i, i + 400).forEach((id) => batch.delete(db.collection('rooms').doc(id)));
      await batch.commit();
    }
  },
);

// Récompense « pub vue » (issues #1890, #1891) : crédit de 30 pièces, appelé par le réseau de pubs.
// Pas d'appel client : la signature AdMob prouve que la vidéo a été vue jusqu'au bout.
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
    const result = await wallet.creditAdOnce(getFirestore(), params.user_id, params.transaction_id);
    res.status(200).json(result);
  } catch (err) {
    if (err instanceof wallet.WalletError) {
      res.status(429).send(err.message);
      return;
    }
    throw err;
  }
});


// Débit d'entrée d'une partie en ligne (issue #1892) : vérifie le solde et débite 10 pièces,
// une seule fois par salle. Le client rejoint la salle ensuite.
exports.joinGame = onCall({ region: 'europe-west1' }, async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Connexion requise');
  }
  const roomId = request.data?.roomId;
  if (typeof roomId !== 'string' || !roomId) {
    throw new HttpsError('invalid-argument', 'Code de salle manquant');
  }
  try {
    const { balance } = await wallet.debitEntryOnce(getFirestore(), request.auth.uid, roomId);
    return { balance };
  } catch (err) {
    if (err instanceof wallet.WalletError) {
      throw new HttpsError(err.code, err.message);
    }
    throw err;
  }
});
