// Tests des règles de forfait (issue #2034) : sortie volontaire = forfait immédiat.
const test = require('node:test');
const assert = require('node:assert/strict');
const { RECONNECT_WINDOW_MS, isGone, reconnectWaitMs } = require('../forfeit_rules');

test('une sortie volontaire (left) n\'attend aucune fenêtre de reconnexion', () => {
  assert.equal(reconnectWaitMs('left'), 0);
});

test('une coupure (offline) garde la fenêtre de reconnexion', () => {
  assert.equal(reconnectWaitMs('offline'), RECONNECT_WINDOW_MS);
  assert.equal(RECONNECT_WINDOW_MS, 15000);
});

test('left et offline comptent comme joueur parti, online non', () => {
  assert.equal(isGone('left'), true);
  assert.equal(isGone('offline'), true);
  assert.equal(isGone('online'), false);
  assert.equal(isGone(null), false);
});
