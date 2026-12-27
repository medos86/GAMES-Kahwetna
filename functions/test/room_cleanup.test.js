// Tests du nettoyage des salles (issues #1883, #1920). Lancés par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { staleCutoffMs, isStaleAt, deleteStaleRooms, STALE_AFTER_MS } = require('../room_cleanup');

const NOW = 1_000_000_000_000;

test('le seuil de suppression est maintenant moins 10 minutes', () => {
  assert.equal(staleCutoffMs(NOW), NOW - STALE_AFTER_MS);
});

test('une salle créée avant le seuil est abandonnée', () => {
  assert.equal(isStaleAt(NOW - STALE_AFTER_MS - 1, staleCutoffMs(NOW)), true);
});

test('une salle récente n\'est pas listée', () => {
  assert.equal(isStaleAt(NOW - 1000, staleCutoffMs(NOW)), false);
});

test('une salle sans createdAt n\'est pas ciblée par la requête', () => {
  assert.equal(isStaleAt(null, staleCutoffMs(NOW)), false);
});

test('index composite status + createdAt présent pour la requête de nettoyage', () => {
  const file = JSON.parse(fs.readFileSync(path.join(__dirname, '../../firestore/firestore.indexes.json'), 'utf8'));
  const index = file.indexes.find((i) => i.collectionGroup === 'rooms');
  assert.deepEqual(index.fields, [
    { fieldPath: 'status', order: 'ASCENDING' },
    { fieldPath: 'createdAt', order: 'ASCENDING' },
  ]);
});

const HOUR = 60 * 60 * 1000;
const at = (ms) => ({ toMillis: () => ms });

/// Faux Firestore : requêtes status + createdAt et suppression récursive.
function fakeDb(rooms) {
  const deleted = [];
  const query = (filters) => ({
    where: (field, op, value) => query([...filters, { field, op, value }]),
    get: async () => ({
      docs: Object.entries(rooms)
        .filter(([, room]) => filters.every(({ field, op, value }) =>
          op === '==' ? room[field] === value : room[field] < value))
        .map(([id, room]) => ({ id, data: () => room })),
    }),
  });
  return {
    deleted,
    collection: () => ({ ...query([]), doc: (id) => id }),
    recursiveDelete: async (ref) => deleted.push(ref),
  };
}

test('supprime récursivement les salles périmées et garde les récentes', async () => {
  const db = fakeDb({
    attente: { status: 'waiting', createdAt: NOW - STALE_AFTER_MS - 1 },
    neuve: { status: 'waiting', createdAt: NOW - 1000 },
    enCours: { status: 'playing', createdAt: NOW - 2 * HOUR },
    oubliee: { status: 'playing', createdAt: NOW - 25 * HOUR },
    finie: { status: 'finished', createdAt: NOW - 3 * HOUR, forfeit: { at: at(NOW - 2 * HOUR) } },
    finieRecemment: { status: 'finished', createdAt: NOW - 3 * HOUR, forfeit: { at: at(NOW - 1000) } },
    finieSansDate: { status: 'finished', createdAt: NOW - 2 * HOUR },
  });
  const ids = await deleteStaleRooms(db, NOW, (ms) => ms);
  assert.deepEqual(ids.sort(), ['attente', 'finie', 'finieSansDate', 'oubliee']);
  assert.deepEqual(db.deleted.sort(), ids);
});
