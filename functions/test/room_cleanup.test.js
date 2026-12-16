// Tests du nettoyage des salles (issue #1883). Lancés par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { staleRoomIds, STALE_AFTER_MS } = require('../room_cleanup');

const NOW = 1_000_000_000_000;

test('supprime une salle en attente plus vieille que le délai', () => {
  const rooms = [{ id: 'OLD', status: 'waiting', createdAtMs: NOW - STALE_AFTER_MS }];
  assert.deepEqual(staleRoomIds(rooms, NOW), ['OLD']);
});

test('garde une salle en attente récente', () => {
  const rooms = [{ id: 'NEW', status: 'waiting', createdAtMs: NOW - 1000 }];
  assert.deepEqual(staleRoomIds(rooms, NOW), []);
});

test('ne touche jamais une partie lancée', () => {
  const rooms = [{ id: 'PLAYING', status: 'playing', createdAtMs: NOW - 10 * STALE_AFTER_MS }];
  assert.deepEqual(staleRoomIds(rooms, NOW), []);
});

test('supprime une ancienne salle sans horodatage', () => {
  const rooms = [{ id: 'LEGACY', status: 'waiting', createdAtMs: null }];
  assert.deepEqual(staleRoomIds(rooms, NOW), ['LEGACY']);
});
