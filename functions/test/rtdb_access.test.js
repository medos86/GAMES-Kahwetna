// Tests de la copie des membres et du nettoyage RTDB (issue #2123).
const test = require('node:test');
const assert = require('node:assert/strict');
const { membersPayload, rtdbAccessPlan } = require('../rtdb_access');

test('chaque joueur devient une entrée uid: true', () => {
  assert.deepEqual(membersPayload(['alice', 'bob']), { alice: true, bob: true });
});

test('une liste absente ou vide donne un objet vide', () => {
  assert.deepEqual(membersPayload(undefined), {});
  assert.deepEqual(membersPayload([]), {});
});

test('les valeurs qui ne sont pas des textes sont ignorées', () => {
  assert.deepEqual(membersPayload(['alice', 42, null, '', { x: 1 }]), { alice: true });
});

test('salle existante : seuls les membres sont mis à jour', () => {
  assert.deepEqual(rtdbAccessPlan('ROOM1', { players: ['alice', 'bob'] }), [
    { path: 'members/ROOM1', value: { alice: true, bob: true } },
  ]);
});

test('salle supprimée : membres, coups, révélation, donne, accords et présence sont effacés', () => {
  assert.deepEqual(rtdbAccessPlan('ROOM1', undefined), [
    { path: 'members/ROOM1', value: null },
    { path: 'moves/ROOM1', value: null },
    { path: 'reveal/ROOM1', value: null },
    { path: 'domino_moves/ROOM1', value: null },
    { path: 'game_moves/ROOM1', value: null },
    { path: 'deal/ROOM1', value: null },
    { path: 'acks/ROOM1', value: null },
    { path: 'presence/ROOM1', value: null },
  ]);
});
