// Tests des notifications de défi (issue #1985). Lancés par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { EVENTS, notificationsFor, notificationKey } = require('../invite_notifications');

test('création : seul le destinataire est notifié', () => {
  assert.deepEqual(notificationsFor(EVENTS.created), [{ to: 'recipient', kind: 'challenged' }]);
});

test('refus, expiration et acceptation : seul l\'expéditeur est notifié', () => {
  assert.deepEqual(notificationsFor(EVENTS.declined), [{ to: 'sender', kind: 'declined' }]);
  assert.deepEqual(notificationsFor(EVENTS.expired), [{ to: 'sender', kind: 'expired' }]);
  assert.deepEqual(notificationsFor(EVENTS.accepted), [{ to: 'sender', kind: 'accepted' }]);
});

test('annulation par l\'expéditeur : aucune notification', () => {
  assert.deepEqual(notificationsFor(EVENTS.cancelled), []);
});

test('événement inconnu : erreur explicite', () => {
  assert.throws(() => notificationsFor('inconnu'), /inconnu/);
});

test('chaque événement produit au plus une notification par destinataire', () => {
  for (const event of Object.values(EVENTS)) {
    const targets = notificationsFor(event).map((n) => n.to);
    assert.equal(new Set(targets).size, targets.length, event);
  }
});

test('la clé d\'idempotence est stable et distincte par notification', () => {
  const a = notificationKey('inv_1', { to: 'sender', kind: 'declined' });
  assert.equal(a, 'inv_1_declined_sender');
  assert.equal(a, notificationKey('inv_1', { to: 'sender', kind: 'declined' }));
  assert.notEqual(a, notificationKey('inv_1', { to: 'sender', kind: 'expired' }));
  assert.notEqual(a, notificationKey('inv_2', { to: 'sender', kind: 'declined' }));
});
