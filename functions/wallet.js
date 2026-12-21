// Solde de pièces du mode en ligne (issues #1890, #1891, #1892).
//
// Document wallets/{uid} : { balance, adsToday, lastAdDate }.
// Historique wallets/{uid}/ledger/{id} : { type, amount, balance, createdAt, roomId?, transactionId? }.
// Écrits uniquement par le serveur ; le client les lit seulement (règles Firestore).
//
// Logique pure : les fonctions prennent l'état courant et renvoient l'état suivant.
// Le stockage transactionnel est injecté (Firestore Admin en production, un faux dans les tests).

const AD_REWARD = 30;
const DAILY_AD_LIMIT = 15;
const ENTRY_COST = 10;
/// Durée d'une réservation (hold) pendant l'attente d'une invitation (issue #1915).
// Égal à kInviteTtlSeconds (lib/core/multiplayer/friend_invites.dart) : test de parité (#1980).
const HOLD_DURATION_MS = 60 * 1000;

/// Jour calendaire (YYYY-MM-DD) à Paris : le compteur de pubs repart à minuit, heure de Paris.
function dayKey(now) {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Paris' }).format(new Date(now));
}

class WalletError extends Error {
  constructor(code, message) {
    super(message);
    this.name = 'WalletError';
    this.code = code;
  }
}

/// État vide d'un joueur qui n'a encore jamais eu de solde.
function emptyWallet() {
  return { balance: 0, adsToday: 0, lastAdDate: null };
}

/// Compteur de pubs remis à zéro quand le jour a changé.
function withTodayCounter(wallet, now) {
  const today = dayKey(now);
  return wallet.lastAdDate === today ? wallet : { ...wallet, adsToday: 0, lastAdDate: today };
}

/// Ligne d'historique (signée : + pour un gain, - pour une dépense).
function ledgerEntry({ type, amount, balance, now, roomId, transactionId }) {
  const entry = { type, amount, balance, createdAt: now };
  if (roomId !== undefined) entry.roomId = roomId;
  if (transactionId !== undefined) entry.transactionId = transactionId;
  return entry;
}

/// Écrit une ligne dans l'historique du joueur, dans la même transaction que le solde.
function writeLedger(db, tx, uid, entry) {
  const ref = db.collection('wallets').doc(uid).collection('ledger').doc();
  tx.set(ref, entry);
}

/// Crédite 30 pièces après une pub vue. Refuse à partir de la 16e pub du jour.
function creditAd(current, now) {
  const wallet = withTodayCounter(current ?? emptyWallet(), now);
  if (wallet.adsToday >= DAILY_AD_LIMIT) {
    throw new WalletError('resource-exhausted', `Limite de ${DAILY_AD_LIMIT} pubs par jour atteinte. Reviens demain.`);
  }
  const next = { ...wallet, balance: wallet.balance + AD_REWARD, adsToday: wallet.adsToday + 1 };
  return { next, balance: next.balance, adsToday: next.adsToday };
}

/// Lit ou crée le solde dans une transaction Firestore, applique [change], puis écrit.
/// Deux appels simultanés ne peuvent pas dépasser une limite ou débiter deux fois.
async function updateWalletInTransaction(db, uid, change, now = Date.now()) {
  const ref = db.collection('wallets').doc(uid);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const current = snap.exists ? snap.data() : null;
    const result = change(current, now);
    tx.set(ref, result.next);
    return result;
  });
}

/// Crédite une pub une seule fois : le même transaction_id du réseau ne crédite pas deux fois.
/// Renvoie { duplicate: true } si la récompense a déjà été enregistrée.
async function creditAdOnce(db, uid, transactionId, now = Date.now()) {
  const walletRef = db.collection('wallets').doc(uid);
  const rewardRef = db.collection('adRewards').doc(transactionId);
  return db.runTransaction(async (tx) => {
    const [rewardSnap, walletSnap] = await Promise.all([tx.get(rewardRef), tx.get(walletRef)]);
    if (rewardSnap.exists) return { duplicate: true };
    const result = creditAd(walletSnap.exists ? walletSnap.data() : null, now);
    tx.set(walletRef, result.next);
    tx.set(rewardRef, { uid, createdAt: now });
    writeLedger(db, tx, uid, ledgerEntry({
      type: 'ad',
      amount: AD_REWARD,
      balance: result.balance,
      now,
      transactionId,
    }));
    return { duplicate: false, balance: result.balance, adsToday: result.adsToday };
  });
}

/// Traite le callback SSV : l'offre « ad_free » ne crédite pas de pièces.
async function processAdReward(db, params, now = Date.now()) {
  if (params.custom_data === 'ad_free') return { skipped: true };
  return creditAdOnce(db, params.user_id, params.transaction_id, now);
}

/// Débite le coût d'entrée d'une partie. Refuse si le solde est insuffisant.
function debitEntry(current, now, message, amount = ENTRY_COST) {
  const wallet = current ?? emptyWallet();
  if (wallet.balance < amount) {
    throw new WalletError('failed-precondition', message ?? `Il te faut ${amount} pièces pour jouer. Regarde une pub pour en gagner.`);
  }
  const next = { ...wallet, balance: wallet.balance - amount };
  return { next, balance: next.balance };
}

/// Réservation active (non expirée) du portefeuille, ou null. Un hold expiré ne compte plus.
function activeHold(wallet, now) {
  const hold = wallet?.hold;
  return hold && hold.until > now ? hold : null;
}

/// Réserve le coût d'entrée pour une invitation sans débiter. Une seule réservation à la fois.
/// Refuse si une réservation active existe, ou si le solde est insuffisant.
function reserveEntry(current, roomId, now, amount = ENTRY_COST) {
  const wallet = current ?? emptyWallet();
  if (activeHold(wallet, now)) {
    throw new WalletError('already-exists', 'Une invitation est déjà en attente. Attends sa réponse ou 60 secondes.');
  }
  if (wallet.balance < amount) {
    throw new WalletError('failed-precondition', `Il te faut ${amount} pièces pour jouer. Regarde une pub pour en gagner.`);
  }
  const next = { ...wallet, hold: { amount, roomId, until: now + HOLD_DURATION_MS } };
  return { next, balance: wallet.balance };
}

module.exports = {
  HOLD_DURATION_MS,
  ledgerEntry,
  writeLedger,
  activeHold,
  reserveEntry,
  AD_REWARD,
  DAILY_AD_LIMIT,
  ENTRY_COST,
  WalletError,
  dayKey,
  emptyWallet,
  creditAd,
  updateWalletInTransaction,
  creditAdOnce,
  processAdReward,
  debitEntry,
};
