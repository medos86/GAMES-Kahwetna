// Tests du nettoyage des salles (issues #1883, #1920). Lancés par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { staleCutoffMs, isStaleAt, STALE_AFTER_MS } = require('../room_cleanup');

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
