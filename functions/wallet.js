// Solde de pièces du mode en ligne (issues #1890, #1891, #1892).
//
// Document wallets/{uid} : { balance, adsToday, lastAdDate }.
// Écrit uniquement par le serveur ; le client le lit seulement (règles Firestore).
//
// Logique pure : les fonctions prennent l'état courant et renvoient l'état suivant.
// Le stockage transactionnel est injecté (Firestore Admin en production, un faux dans les tests).

const AD_REWARD = 30;
const DAILY_AD_LIMIT = 10;
const ENTRY_COST = 10;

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

/// Crédite 30 pièces après une pub vue. Refuse à partir de la 11e pub du jour.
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
    return { duplicate: false, balance: result.balance, adsToday: result.adsToday };
  });
}

/// Débite le coût d'entrée d'une partie. Refuse si le solde est insuffisant.
function debitEntry(current, now) {
  const wallet = current ?? emptyWallet();
  if (wallet.balance < ENTRY_COST) {
    throw new WalletError('failed-precondition', `Il te faut ${ENTRY_COST} pièces pour jouer. Regarde une pub pour en gagner.`);
  }
  const next = { ...wallet, balance: wallet.balance - ENTRY_COST };
  return { next, balance: next.balance };
}

/// Débit d'entrée pour une salle, une seule fois : un nouvel appel pour la même salle ne redébite pas.
/// Renvoie { duplicate: true } si ce joueur a déjà payé cette salle.
async function debitEntryOnce(db, uid, roomId, now = Date.now()) {
  const walletRef = db.collection('wallets').doc(uid);
  const entryRef = db.collection('entries').doc(`${roomId}_${uid}`);
  return db.runTransaction(async (tx) => {
    const [entrySnap, walletSnap] = await Promise.all([tx.get(entryRef), tx.get(walletRef)]);
    if (entrySnap.exists) return { duplicate: true, balance: walletSnap.exists ? walletSnap.data().balance : 0 };
    const result = debitEntry(walletSnap.exists ? walletSnap.data() : null, now);
    tx.set(walletRef, result.next);
    tx.set(entryRef, { uid, roomId, createdAt: now });
    return { duplicate: false, balance: result.balance };
  });
}

module.exports = {
  AD_REWARD,
  DAILY_AD_LIMIT,
  ENTRY_COST,
  WalletError,
  dayKey,
  emptyWallet,
  creditAd,
  updateWalletInTransaction,
  creditAdOnce,
  debitEntry,
  debitEntryOnce,
};
