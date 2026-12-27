// Durée de vie des documents temporaires (issue #1941), appliquée toutes les 6 h.
// invites/incoming : Timestamp Firestore ; adRewards, rateLimits, hold : millisecondes.

const { HOUR_MS } = require('./rate_limit');

const DAY_MS = 24 * HOUR_MS;
const FRIEND_REQUEST_TTL_MS = 15 * DAY_MS;
const AD_REWARD_TTL_MS = 15 * DAY_MS;
// Le solde vit dans wallets/{uid} : purger l'historique ne change pas les pièces (#1942).
const LEDGER_TTL_MS = 60 * DAY_MS;
const BATCH_LIMIT = 400;

/// Supprime, par lots, tous les documents renvoyés par la requête. Renvoie leur nombre.
async function deleteByQuery(db, query) {
  let total = 0;
  for (;;) {
    const snap = await query.limit(BATCH_LIMIT).get();
    if (snap.docs.length === 0) return total;
    const batch = db.batch();
    snap.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    total += snap.docs.length;
    if (snap.docs.length < BATCH_LIMIT) return total;
  }
}

/// Retire les réservations expirées. La transaction relit : une réservation reposée entre-temps reste.
async function releaseExpiredHolds(db, now) {
  const snap = await db.collection('wallets').where('hold.until', '<=', now).get();
  let released = 0;
  for (const doc of snap.docs) {
    released += await db.runTransaction(async (tx) => {
      const wallet = await tx.get(doc.ref);
      const hold = wallet.exists ? wallet.data().hold : null;
      if (!hold || hold.until > now) return 0;
      tx.set(doc.ref, { ...wallet.data(), hold: null });
      return 1;
    });
  }
  return released;
}

async function deleteExpiredData(db, now, toTimestamp) {
  return {
    invites: await deleteByQuery(db, db.collectionGroup('invites').where('expiresAt', '<', toTimestamp(now))),
    friendRequests: await deleteByQuery(
      db,
      db.collectionGroup('incoming').where('createdAt', '<', toTimestamp(now - FRIEND_REQUEST_TTL_MS)),
    ),
    rateLimits: await deleteByQuery(db, db.collection('rateLimits').where('windowStart', '<=', now - HOUR_MS)),
    adRewards: await deleteByQuery(db, db.collection('adRewards').where('createdAt', '<', now - AD_REWARD_TTL_MS)),
    ledger: await deleteByQuery(db, db.collectionGroup('ledger').where('createdAt', '<', now - LEDGER_TTL_MS)),
    holds: await releaseExpiredHolds(db, now),
  };
}

module.exports = {
  deleteByQuery,
  releaseExpiredHolds,
  deleteExpiredData,
  FRIEND_REQUEST_TTL_MS,
  AD_REWARD_TTL_MS,
  LEDGER_TTL_MS,
};
