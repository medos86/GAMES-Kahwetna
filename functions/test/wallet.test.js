// Tests du solde de pièces (issue #1891). Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const {
  AD_REWARD,
  DAILY_AD_LIMIT,
  WalletError,
  creditAd,
  creditAdOnce,
  dayKey,
  ledgerEntry,
  processAdReward,
  updateWalletInTransaction,
} = require('../wallet');

// 2026-12-16 10:00 à Paris (UTC+1 en hiver).
const NOON_PARIS = Date.parse('2026-12-16T10:00:00+01:00');

test('une pub vue crédite 30 pièces et compte la pub du jour', () => {
  const { next, balance, adsToday } = creditAd(null, NOON_PARIS);
  assert.equal(AD_REWARD, 30);
  assert.equal(balance, 30);
  assert.equal(adsToday, 1);
  assert.equal(next.lastAdDate, '2026-12-16');
});

test('la 15e pub du jour est acceptée, la 16e est refusée', () => {
  let wallet = null;
  for (let i = 0; i < DAILY_AD_LIMIT; i++) {
    wallet = creditAd(wallet, NOON_PARIS).next;
  }
  assert.equal(wallet.balance, 30 * DAILY_AD_LIMIT);
  assert.throws(
    () => creditAd(wallet, NOON_PARIS),
    (err) => err instanceof WalletError && err.code === 'resource-exhausted' && /15 pubs/.test(err.message),
  );
});

test('le compteur repart à zéro le jour suivant (heure de Paris)', () => {
  let wallet = null;
  for (let i = 0; i < DAILY_AD_LIMIT; i++) wallet = creditAd(wallet, NOON_PARIS).next;
  const tomorrow = Date.parse('2026-12-17T00:30:00+01:00');
  const { balance, adsToday } = creditAd(wallet, tomorrow);
  assert.equal(adsToday, 1);
  assert.equal(balance, 30 * DAILY_AD_LIMIT + 30);
});

test('le jour se calcule à Paris, pas en UTC', () => {
  // 23:30 UTC le 16 = 00:30 à Paris le 17.
  assert.equal(dayKey(Date.parse('2026-12-16T23:30:00Z')), '2026-12-17');
});

test('transaction : le solde est écrit et renvoyé', async () => {
  const data = new Map();
  const db = {
    collection: () => ({ doc: (id) => ({ path: id }) }),
    runTransaction: async (fn) => fn({
      get: async (ref) => ({ exists: data.has(ref.path), data: () => data.get(ref.path) }),
      set: (ref, value) => data.set(ref.path, value),
    }),
  };
  const first = await updateWalletInTransaction(db, 'alice', creditAd, NOON_PARIS);
  const second = await updateWalletInTransaction(db, 'alice', creditAd, NOON_PARIS);
  assert.equal(first.balance, 30);
  assert.equal(second.balance, 60);
  assert.equal(data.get('alice').adsToday, 2);
});

test('creditAdOnce : un même transaction_id ne crédite pas deux fois', async () => {
  const data = new Map();
  const db = fakeWalletDb(data);
  const first = await creditAdOnce(db, 'alice', 'tx-1', NOON_PARIS);
  const replay = await creditAdOnce(db, 'alice', 'tx-1', NOON_PARIS);
  assert.equal(first.duplicate, false);
  assert.equal(first.balance, 30);
  assert.equal(replay.duplicate, true);
  assert.equal(data.get('wallets/alice').balance, 30);
});

test('une pub créditée ajoute une ligne d historique signée (+30)', async () => {
  const data = new Map();
  const db = fakeWalletDb(data);
  await creditAdOnce(db, 'alice', 'tx-2', NOON_PARIS);
  const rows = [...data.entries()].filter(([path]) => path.includes('/ledger/')).map(([, v]) => v);
  assert.equal(rows.length, 1);
  assert.deepEqual(rows[0], { type: 'ad', amount: 30, balance: 30, createdAt: NOON_PARIS, transactionId: 'tx-2' });
});

test('une replay de pub ne crée pas de deuxième ligne d historique', async () => {
  const data = new Map();
  const db = fakeWalletDb(data);
  await creditAdOnce(db, 'alice', 'tx-3', NOON_PARIS);
  await creditAdOnce(db, 'alice', 'tx-3', NOON_PARIS);
  const rows = [...data.keys()].filter((path) => path.includes('/ledger/'));
  assert.equal(rows.length, 1);
});

test('une vidéo sans pub ne crédite pas de pièces', async () => {
  const data = new Map();
  const result = await processAdReward(fakeWalletDb(data), {
    user_id: 'alice',
    transaction_id: 'tx-ad-free',
    custom_data: 'ad_free',
  }, NOON_PARIS);

  assert.deepEqual(result, { skipped: true });
  assert.equal(data.size, 0);
});

test('une vidéo pour pièces garde le crédit SSV de 30 pièces', async () => {
  const data = new Map();
  const result = await processAdReward(fakeWalletDb(data), {
    user_id: 'alice',
    transaction_id: 'tx-coins',
    custom_data: 'wallet_coins',
  }, NOON_PARIS);

  assert.equal(result.balance, 30);
  assert.equal(data.get('wallets/alice').balance, 30);
});

test('ledgerEntry : une dépense garde son signe, un room id optionnel', () => {
  assert.deepEqual(
    ledgerEntry({ type: 'entry', amount: -10, balance: 20, now: 5, roomId: 'ABC123' }),
    { type: 'entry', amount: -10, balance: 20, createdAt: 5, roomId: 'ABC123' },
  );
  assert.deepEqual(ledgerEntry({ type: 'ad', amount: 30, balance: 30, now: 5 }), { type: 'ad', amount: 30, balance: 30, createdAt: 5 });
});

/// Faux Firestore : chaque document peut avoir des sous-collections, un id est généré si absent.
function fakeWalletDb(data) {
  let counter = 0;
  const docs = (base) => (id) => {
    const docId = id ?? `auto${++counter}`;
    const path = base ? `${base}/${docId}` : docId;
    return {
      path,
      collection: (sub) => ({ doc: docs(`${path}/${sub}`) }),
    };
  };
  return {
    collection: (name) => ({ doc: docs(name) }),
    runTransaction: async (fn) => fn({
      get: async (ref) => ({ exists: data.has(ref.path), data: () => data.get(ref.path) }),
      set: (ref, value) => data.set(ref.path, value),
    }),
  };
}
