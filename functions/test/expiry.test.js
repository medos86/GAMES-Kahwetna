// Tests de la durée de vie des documents temporaires (issue #1941).
const test = require('node:test');
const assert = require('node:assert/strict');
const { deleteExpiredData, FRIEND_REQUEST_TTL_MS, AD_REWARD_TTL_MS, LEDGER_TTL_MS } = require('../expiry');

const NOW = 1_000_000_000_000;
const HOUR = 60 * 60 * 1000;

/// Faux Firestore : documents indexés par chemin, requêtes where/limit, lot et transaction.
function fakeDb(docs) {
  const store = new Map(Object.entries(docs));
  const read = (data, field) => field.split('.').reduce((o, k) => o?.[k], data);
  const ops = { '<': (a, b) => a < b, '<=': (a, b) => a <= b };
  const query = (name) => ({
    where: (field, op, value) => {
      const get = async (max = Infinity) => ({
        docs: [...store.entries()]
          .filter(([path]) => path.split('/').at(-2) === name)
          .filter(([, data]) => read(data, field) !== undefined && ops[op](read(data, field), value))
          .slice(0, max)
          .map(([path]) => ({ ref: path })),
      });
      return { get, limit: (max) => ({ get: () => get(max) }) };
    },
  });
  return {
    store,
    collection: query,
    collectionGroup: query,
    batch: () => {
      const refs = [];
      return { delete: (ref) => refs.push(ref), commit: async () => refs.forEach((r) => store.delete(r)) };
    },
    runTransaction: (run) =>
      run({
        get: async (ref) => ({ exists: store.has(ref), data: () => store.get(ref) }),
        set: (ref, value) => store.set(ref, value),
      }),
  };
}

test('supprime ce qui a dépassé sa durée de vie et garde le reste', async () => {
  const db = fakeDb({
    'users/a/invites/vieille': { expiresAt: NOW - 1 },
    'users/a/invites/vive': { expiresAt: NOW + 1000 },
    'friendRequests/a/incoming/vieille': { createdAt: NOW - FRIEND_REQUEST_TTL_MS - 1 },
    'friendRequests/a/incoming/vive': { createdAt: NOW - HOUR },
    'rateLimits/a_invite': { windowStart: NOW - 2 * HOUR },
    'rateLimits/b_invite': { windowStart: NOW - 1000 },
    'adRewards/vieille': { createdAt: NOW - AD_REWARD_TTL_MS - 1 },
    'adRewards/vive': { createdAt: NOW - HOUR },
    'wallets/a': { balance: 30, hold: { until: NOW - 1 } },
    'wallets/b': { balance: 30, hold: { until: NOW + 1000 } },
  });

  const counts = await deleteExpiredData(db, NOW, (ms) => ms);

  assert.deepEqual(counts, { invites: 1, friendRequests: 1, rateLimits: 1, adRewards: 1, ledger: 0, holds: 1 });
  assert.deepEqual([...db.store.keys()].filter((k) => k.endsWith('vieille')), []);
  assert.equal(db.store.has('rateLimits/a_invite'), false);
  assert.deepEqual(db.store.get('wallets/a'), { balance: 30, hold: null });
  assert.equal(db.store.get('wallets/b').hold.until, NOW + 1000);
});

test('supprime plus d\'un lot de 400 documents', async () => {
  const docs = {};
  for (let i = 0; i < 901; i++) docs[`adRewards/t${i}`] = { createdAt: 0 };
  const db = fakeDb(docs);
  const counts = await deleteExpiredData(db, NOW, (ms) => ms);
  assert.equal(counts.adRewards, 901);
  assert.equal(db.store.size, 0);
});

test('historique des pièces : 60 jours gardés, solde intact', async () => {
  const db = fakeDb({
    'wallets/a': { balance: 30 },
    'wallets/a/ledger/vieille': { createdAt: NOW - LEDGER_TTL_MS - 1 },
    'wallets/a/ledger/limite': { createdAt: NOW - LEDGER_TTL_MS },
  });
  const counts = await deleteExpiredData(db, NOW, (ms) => ms);
  assert.equal(counts.ledger, 1);
  assert.deepEqual([...db.store.keys()], ['wallets/a', 'wallets/a/ledger/limite']);
  assert.equal(db.store.get('wallets/a').balance, 30);
});
