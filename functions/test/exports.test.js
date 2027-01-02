// Test de non-régression après la montée de firebase-admin / firebase-functions (issue #1995).
// Charge functions/index.js et vérifie que chaque fonction attendue est exportée.
// Lancé par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');

const EXPECTED = [
  'adRewardCallback',
  'cancelRoomPaid',
  'checkFriendAction',
  'cleanupStaleRooms',
  'createRoomPaid',
  'declineRoomPaid',
  'deleteAccount',
  'forfeitOnDisconnect',
  'joinRoomPaid',
  'launchLobby',
  'notifyInviteClosed',
  'notifyInviteCreated',
  'setLobbySeat',
  'syncRtdbRoomAccess',
];

test('index.js exporte toutes les Cloud Functions attendues', () => {
  const exported = require('../index.js');
  for (const name of EXPECTED) {
    assert.equal(typeof exported[name], 'function', `fonction manquante : ${name}`);
  }
});

test('aucune fonction exportée en plus sans être ajoutée à la liste', () => {
  const exported = Object.keys(require('../index.js')).sort();
  assert.deepEqual(exported, [...EXPECTED].sort());
});
