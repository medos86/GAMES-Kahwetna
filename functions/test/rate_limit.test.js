// Tests de la limitation de débit (issue #1740). Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { consumeAction, consumeInTransaction, RateLimitError, LIMITS, HOUR_MS } = require('../rate_limit');

/// Faux Firestore avec transaction : un magasin chemin -> données.
function fakeFirestore() {
  const data = new Map();
  return {
    data,
    collection: () => ({
      doc: (id) => ({ path: id }),
    }),
    runTransaction: async (fn) => fn({
      get: async (ref) => ({ exists: data.has(ref.path), data: () => data.get(ref.path) }),
      set: (ref, value) => data.set(ref.path, value),
    }),
  };
}

/// Faux magasin en mémoire, avec la même forme que le stockage réel.
function memoryStore() {
  const data = new Map();
  return {
    get: async (key) => data.get(key) ?? null,
    set: async (key, value) => data.set(key, value),
  };
}

test('le compteur décrémente les actions restantes à chaque appel', async () => {
  const store = memoryStore();
  const now = 1_000_000;
  const first = await consumeAction(store, 'alice', 'invite', now);
  const second = await consumeAction(store, 'alice', 'invite', now + 1000);
  assert.equal(first, LIMITS.invite - 1);
  assert.equal(second, LIMITS.invite - 2);
});

test('le dépassement de la limite renvoie une erreur claire', async () => {
  const store = memoryStore();
  const now = 1_000_000;
  for (let i = 0; i < LIMITS.friendCodeAttempt; i++) {
    await consumeAction(store, 'bob', 'friendCodeAttempt', now);
  }
  await assert.rejects(
    () => consumeAction(store, 'bob', 'friendCodeAttempt', now),
    (err) => {
      assert.ok(err instanceof RateLimitError);
      assert.equal(err.code, 'resource-exhausted');
      assert.equal(err.limit, LIMITS.friendCodeAttempt);
      assert.match(err.message, /Trop de tentatives/);
      return true;
    },
  );
});

test('le compteur se réinitialise après une heure', async () => {
  const store = memoryStore();
  const start = 1_000_000;
  for (let i = 0; i < LIMITS.invite; i++) {
    await consumeAction(store, 'carol', 'invite', start);
  }
  await assert.rejects(() => consumeAction(store, 'carol', 'invite', start + 1000));

  // Une heure plus tard, la fenêtre est neuve : l'action repasse.
  const remaining = await consumeAction(store, 'carol', 'invite', start + HOUR_MS);
  assert.equal(remaining, LIMITS.invite - 1);
});

test('les limites sont indépendantes par joueur et par action', async () => {
  const store = memoryStore();
  const now = 1_000_000;
  for (let i = 0; i < LIMITS.invite; i++) {
    await consumeAction(store, 'dan', 'invite', now);
  }
  // Dan est bloqué pour les invitations, mais pas pour la saisie de code,
  // et un autre joueur n'est pas touché.
  await assert.rejects(() => consumeAction(store, 'dan', 'invite', now));
  assert.equal(await consumeAction(store, 'dan', 'friendCodeAttempt', now), LIMITS.friendCodeAttempt - 1);
  assert.equal(await consumeAction(store, 'erin', 'invite', now), LIMITS.invite - 1);
});

test('une action inconnue est refusée', async () => {
  await assert.rejects(
    () => consumeAction(memoryStore(), 'frank', 'inconnue', 1),
    /Action de limitation inconnue/,
  );
});

test('la transaction applique la même limite que le magasin en mémoire', async () => {
  const db = fakeFirestore();
  const now = 1_000_000;
  for (let i = 0; i < LIMITS.invite; i++) {
    await consumeInTransaction(db, 'gina', 'invite', now);
  }
  await assert.rejects(() => consumeInTransaction(db, 'gina', 'invite', now), RateLimitError);
  assert.equal(await consumeInTransaction(db, 'gina', 'invite', now + HOUR_MS), LIMITS.invite - 1);
});
