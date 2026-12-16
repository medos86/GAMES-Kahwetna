// Tests du solde de pièces (issue #1891). Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { AD_REWARD, DAILY_AD_LIMIT, WalletError, creditAd, dayKey, updateWalletInTransaction } = require('../wallet');

// 2026-12-16 10:00 à Paris (UTC+1 en hiver).
const NOON_PARIS = Date.parse('2026-12-16T10:00:00+01:00');

test('une pub vue crédite 30 pièces et compte la pub du jour', () => {
  const { next, balance, adsToday } = creditAd(null, NOON_PARIS);
  assert.equal(AD_REWARD, 30);
  assert.equal(balance, 30);
  assert.equal(adsToday, 1);
  assert.equal(next.lastAdDate, '2026-12-16');
});

test('la 10e pub est acceptée, la 11e est refusée', () => {
  let wallet = null;
  for (let i = 0; i < DAILY_AD_LIMIT; i++) {
    wallet = creditAd(wallet, NOON_PARIS).next;
  }
  assert.equal(wallet.balance, 30 * DAILY_AD_LIMIT);
  assert.throws(
    () => creditAd(wallet, NOON_PARIS),
    (err) => err instanceof WalletError && err.code === 'resource-exhausted' && /10 pubs/.test(err.message),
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
  const { creditAdOnce } = require('../wallet');
  const data = new Map();
  const db = {
    collection: (name) => ({ doc: (id) => ({ path: `${name}/${id}` }) }),
    runTransaction: async (fn) => fn({
      get: async (ref) => ({ exists: data.has(ref.path), data: () => data.get(ref.path) }),
      set: (ref, value) => data.set(ref.path, value),
    }),
  };
  const first = await creditAdOnce(db, 'alice', 'tx-1', NOON_PARIS);
  const replay = await creditAdOnce(db, 'alice', 'tx-1', NOON_PARIS);
  assert.equal(first.duplicate, false);
  assert.equal(first.balance, 30);
  assert.equal(replay.duplicate, true);
  assert.equal(data.get('wallets/alice').balance, 30);
});
