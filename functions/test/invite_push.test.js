// Tests de la notification d'invitation (issue #1985). Lancés par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { INVITE_PUSH_TEXT, buildInvitePush, buildInviteClosePush, invalidTokensFrom, notifyInvitee, notifyInviteClosed, usableTokens } = require('../invite_push');

/** Faux Firestore : collection(...).get() et doc(...).delete(), avec trace des suppressions. */
function fakeDb(devices) {
  const deleted = [];
  return {
    deleted,
    collection: (path) => ({
      get: async () => ({
        docs: (devices[path] ?? []).map((d) => ({ id: d.id, data: () => d.data ?? {} })),
      }),
    }),
    doc: (path) => ({ delete: async () => { deleted.push(path); } }),
  };
}

/** Faux messaging : répond selon [responder(tokens)]. */
function fakeMessaging(responder = (tokens) => tokens.map(() => ({ success: true }))) {
  const calls = [];
  return {
    calls,
    sendEachForMulticast: async (message) => {
      calls.push(message);
      const responses = responder(message.tokens);
      return { successCount: responses.filter((r) => r.success).length, responses };
    },
  };
}

test('texte générique : pas de données de jeu dans la charge utile', () => {
  const msg = buildInvitePush({ tokens: ['a'], inviteId: 'inv_1', locale: 'fr' });
  assert.equal(msg.notification.body, INVITE_PUSH_TEXT.fr.body);
  assert.deepEqual(msg.data, { type: 'invite', inviteId: 'inv_1' });
});

test('langue inconnue : repli sur le français', () => {
  const msg = buildInvitePush({ tokens: ['a'], inviteId: 'x', locale: 'de' });
  assert.equal(msg.notification.title, INVITE_PUSH_TEXT.fr.title);
});

test('arabe disponible', () => {
  const msg = buildInvitePush({ tokens: ['a'], inviteId: 'x', locale: 'ar' });
  assert.equal(msg.notification.body, INVITE_PUSH_TEXT.ar.body);
});

test('jetons absents, vides ou invalides : ignorés et dédoublonnés', () => {
  assert.deepEqual(usableTokens(['a', '', '  ', null, 3, 'a', ' b ']), ['a', 'b']);
  assert.deepEqual(usableTokens([]), []);
});

test('jeton invalide ou non enregistré : seul celui-ci est retenu pour suppression', () => {
  const tokens = ['ok', 'gone', 'bad', 'other'];
  const responses = [
    { success: true },
    { success: false, error: { code: 'messaging/registration-token-not-registered' } },
    { success: false, error: { code: 'messaging/invalid-registration-token' } },
    { success: false, error: { code: 'messaging/internal-error' } },
  ];
  assert.deepEqual(invalidTokensFrom(tokens, responses), ['gone', 'bad']);
});

test('aucun jeton : FCM n\'est pas appelé', async () => {
  const messaging = fakeMessaging();
  const result = await notifyInvitee({ db: fakeDb({}), messaging, uid: 'u1', inviteId: 'inv' });
  assert.deepEqual(result, { sent: 0, pruned: 0 });
  assert.equal(messaging.calls.length, 0);
});

test('jeton renouvelé : envoi réussi, rien supprimé', async () => {
  const db = fakeDb({ 'users/u1/devices': [{ id: 't1' }] });
  const messaging = fakeMessaging();
  const result = await notifyInvitee({ db, messaging, uid: 'u1', inviteId: 'inv' });
  assert.deepEqual(result, { sent: 1, pruned: 0 });
  assert.deepEqual(db.deleted, []);
});

test('jeton expiré : supprimé de users/{uid}/devices', async () => {
  const db = fakeDb({ 'users/u1/devices': [{ id: 't1' }, { id: 't2' }] });
  const messaging = fakeMessaging((tokens) => tokens.map((t) => (t === 't2'
    ? { success: false, error: { code: 'messaging/registration-token-not-registered' } }
    : { success: true })));
  const result = await notifyInvitee({ db, messaging, uid: 'u1', inviteId: 'inv' });
  assert.deepEqual(result, { sent: 1, pruned: 1 });
  assert.deepEqual(db.deleted, ['users/u1/devices/t2']);
});

test('langues différentes : un envoi par langue', async () => {
  const db = fakeDb({
    'users/u1/devices': [
      { id: 't1', data: { locale: 'fr' } },
      { id: 't2', data: { locale: 'ar' } },
    ],
  });
  const messaging = fakeMessaging();
  await notifyInvitee({ db, messaging, uid: 'u1', inviteId: 'inv' });
  assert.equal(messaging.calls.length, 2);
  const bodies = messaging.calls.map((c) => c.notification.body).sort();
  assert.deepEqual(bodies, [INVITE_PUSH_TEXT.ar.body, INVITE_PUSH_TEXT.fr.body].sort());
});

test('retrait : message silencieux, sans texte visible ni donnée de jeu', () => {
  const msg = buildInviteClosePush({ tokens: ['a'], inviteId: 'inv_1' });
  assert.equal(msg.notification, undefined);
  assert.deepEqual(msg.data, { type: 'invite_closed', inviteId: 'inv_1' });
  assert.equal(msg.apns.payload.aps['content-available'], 1);
});

test('retrait : envoyé à tous les appareils du destinataire, jetons invalides supprimés', async () => {
  const db = fakeDb({ 'users/u1/devices': [{ id: 't1' }, { id: 't2' }] });
  const messaging = fakeMessaging((tokens) => tokens.map((t) => (t === 't2'
    ? { success: false, error: { code: 'messaging/registration-token-not-registered' } }
    : { success: true })));
  const result = await notifyInviteClosed({ db, messaging, uid: 'u1', inviteId: 'inv' });
  assert.deepEqual(result, { sent: 1, pruned: 1 });
  assert.equal(messaging.calls[0].data.type, 'invite_closed');
  assert.deepEqual(db.deleted, ['users/u1/devices/t2']);
});

test('retrait sans appareil : FCM n\'est pas appelé', async () => {
  const messaging = fakeMessaging();
  const result = await notifyInviteClosed({ db: fakeDb({}), messaging, uid: 'u1', inviteId: 'inv' });
  assert.deepEqual(result, { sent: 0, pruned: 0 });
  assert.equal(messaging.calls.length, 0);
});

test('titre selon le jeu : Domino affiché pour une invitation Domino (#2133)', () => {
  const fr = buildInvitePush({ tokens: ['a'], inviteId: 'x', locale: 'fr', game: 'domino' });
  assert.equal(fr.notification.title, 'Domino');
  assert.equal(fr.notification.body, INVITE_PUSH_TEXT.fr.body);
  const ar = buildInvitePush({ tokens: ['a'], inviteId: 'x', locale: 'ar', game: 'domino' });
  assert.equal(ar.notification.title, 'الدومينو');
});

test('titre Chkobba inchangé sans jeu ou pour Chkobba', () => {
  assert.equal(buildInvitePush({ tokens: ['a'], inviteId: 'x', locale: 'fr' }).notification.title, 'Chkobba');
  assert.equal(buildInvitePush({ tokens: ['a'], inviteId: 'x', locale: 'fr', game: 'chkobba' }).notification.title, 'Chkobba');
});

test('notifyInvitee transmet le jeu jusqu\'au titre', async () => {
  const db = fakeDb({ 'users/u1/devices': [{ id: 't1', data: { locale: 'fr' } }] });
  const messaging = fakeMessaging();
  await notifyInvitee({ db, messaging, uid: 'u1', inviteId: 'inv', game: 'domino' });
  assert.equal(messaging.calls[0].notification.title, 'Domino');
});

test('invitation visible : priorité haute Android et APNs 10 (livraison fiable)', () => {
  const msg = buildInvitePush({ tokens: ['a'], inviteId: 'inv_9', locale: 'fr' });
  assert.equal(msg.android.priority, 'high');
  assert.equal(msg.apns.headers['apns-priority'], '10');
});
