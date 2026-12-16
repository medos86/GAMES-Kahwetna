// Tests du débit d'entrée (issue #1892). Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { ENTRY_COST, WalletError, debitEntry, debitEntryOnce } = require('../wallet');

/// Faux Firestore : les transactions sont exécutées l'une après l'autre (comme un verrou).
function fakeDb() {
  const data = new Map();
  let queue = Promise.resolve();
  return {
    data,
    collection: (name) => ({ doc: (id) => ({ path: `${name}/${id}` }) }),
    runTransaction: (fn) => {
      const run = queue.then(() => fn({
        get: async (ref) => ({ exists: data.has(ref.path), data: () => data.get(ref.path) }),
        set: (ref, value) => data.set(ref.path, value),
      }));
      queue = run.catch(() => {});
      return run;
    },
  };
}

test('une entrée coûte 10 pièces', () => {
  assert.equal(ENTRY_COST, 10);
  const { next, balance } = debitEntry({ balance: 25, adsToday: 0, lastAdDate: null }, 0);
  assert.equal(balance, 15);
  assert.equal(next.balance, 15);
});

test('refus si le solde est insuffisant, sans débit', () => {
  assert.throws(
    () => debitEntry({ balance: 9, adsToday: 0, lastAdDate: null }, 0),
    (err) => err instanceof WalletError && err.code === 'failed-precondition' && /10 pièces/.test(err.message),
  );
});

test('refus sans solde du tout (joueur neuf)', () => {
  assert.throws(() => debitEntry(null, 0), WalletError);
});

test('débit d\'une salle : le solde baisse de 10', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', { balance: 30, adsToday: 0, lastAdDate: null });
  const res = await debitEntryOnce(db, 'alice', 'ROOM1', 0);
  assert.equal(res.duplicate, false);
  assert.equal(res.balance, 20);
});

test('pas de double débit pour la même salle', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', { balance: 30, adsToday: 0, lastAdDate: null });
  await debitEntryOnce(db, 'alice', 'ROOM1', 0);
  const replay = await debitEntryOnce(db, 'alice', 'ROOM1', 0);
  assert.equal(replay.duplicate, true);
  assert.equal(db.data.get('wallets/alice').balance, 20);
});

test('appels simultanés : seul le solde suffisant passe', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', { balance: 10, adsToday: 0, lastAdDate: null });
  const results = await Promise.allSettled([
    debitEntryOnce(db, 'alice', 'ROOM1', 0),
    debitEntryOnce(db, 'alice', 'ROOM2', 0),
  ]);
  const ok = results.filter((r) => r.status === 'fulfilled');
  const ko = results.filter((r) => r.status === 'rejected');
  assert.equal(ok.length, 1);
  assert.equal(ko.length, 1);
  assert.equal(db.data.get('wallets/alice').balance, 0);
});
