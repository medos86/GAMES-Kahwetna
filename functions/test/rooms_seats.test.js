// Salles à plus de 2 joueurs (#2359).
const test = require('node:test');
const assert = require('node:assert/strict');
const { createRoomPaid, joinRoomPaid, decideJoin, WalletError } = require('../rooms');
const { fakeDb, withCoins, NOW } = require('./support/fake_db');

const ids = ['a', 'b', 'c', 'd', 'e'];

async function room4(payAll = false, coins = 100) {
  const db = fakeDb();
  for (const uid of ids) withCoins(db, uid, coins);
  // Objectif Chkobba pour le prix ; les places suivent le jeu Rami (pas encore payant, #2366).
  await createRoomPaid(db, { code: 'ROOM1', uid: 'a', playerId: 'a-id', name: 'a', now: NOW, createdAt: 'TS', payAll });
  db.data.set('rooms/ROOM1', { ...db.data.get('rooms/ROOM1'), gameId: 'rami', capacity: 4, humans: 4 });
  return db;
}

const join = (db, uid) => joinRoomPaid(db, { code: 'ROOM1', uid, playerId: `${uid}-id`, name: uid, now: NOW });
const balances = (db) => ids.map((uid) => db.data.get(`wallets/${uid}`).balance);

test('decideJoin à 3 et 4 joueurs', () => {
  assert.equal(decideJoin(['a', 'b'], 'c', 3), 'joined');
  assert.equal(decideJoin(['a', 'b', 'c'], 'd', 3), 'full');
  assert.equal(decideJoin(['a', 'b', 'c', 'd'], 'e', 4), 'full');
});

test('arrivées successives : aucun débit avant le dernier, puis tous débités', async () => {
  const db = await room4();
  assert.deepEqual(await join(db, 'b'), { outcome: 'joined', seat: 1, balance: 100 });
  assert.equal((await join(db, 'c')).seat, 2);
  assert.equal(db.data.get('rooms/ROOM1').status, 'waiting');
  assert.deepEqual(balances(db), [100, 100, 100, 100, 100]);
  assert.deepEqual(await join(db, 'd'), { outcome: 'joined', seat: 3, balance: 90 });
  assert.equal(db.data.get('rooms/ROOM1').status, 'playing');
  assert.deepEqual(balances(db), [90, 90, 90, 90, 100]);
  assert.equal(db.data.get('wallets/a').hold, null);
  assert.equal((await join(db, 'e')).outcome, 'full');
});

test('arrivées simultanées : 3 entrent, le 5e joueur reçoit full', async () => {
  const db = await room4();
  const results = await Promise.all(['b', 'c', 'd', 'e'].map((uid) => join(db, uid)));
  assert.deepEqual(results.map((r) => r.outcome), ['joined', 'joined', 'joined', 'full']);
  assert.deepEqual(db.data.get('rooms/ROOM1').seats, { a: 0, b: 1, c: 2, d: 3 });
  assert.equal(db.data.get('wallets/e').balance, 100);
});

test('reconnexion : même siège, aucun nouveau débit', async () => {
  const db = await room4();
  for (const uid of ['b', 'c', 'd']) await join(db, uid);
  assert.deepEqual(await join(db, 'c'), { outcome: 'rejoined', seat: 2 });
  assert.equal(db.data.get('wallets/c').balance, 90);
});

test('payAll : l invitant paie les 4 parts au lancement', async () => {
  const db = await room4(true);
  for (const uid of ['b', 'c', 'd']) await join(db, uid);
  assert.deepEqual(balances(db), [60, 100, 100, 100, 100]);
});

test('un joueur ruiné avant le lancement : rien n est débité', async () => {
  const db = await room4();
  await join(db, 'b');
  withCoins(db, 'b', 0);
  await join(db, 'c');
  await assert.rejects(join(db, 'd'), WalletError);
  assert.deepEqual(db.data.get('rooms/ROOM1').players, ['a', 'b', 'c']);
  assert.equal(db.data.get('wallets/c').balance, 100);
});

test('arrivant sans pièces : refusé dès son arrivée', async () => {
  const db = await room4();
  withCoins(db, 'b', 0);
  await assert.rejects(join(db, 'b'), WalletError);
  assert.deepEqual(db.data.get('rooms/ROOM1').players, ['a']);
});

test('création : places refusées si le jeu ne les propose pas', async () => {
  const db = fakeDb();
  withCoins(db, 'a', 100);
  const base = { code: 'ROOM1', uid: 'a', playerId: 'a-id', name: 'a', now: NOW, createdAt: 'TS' };
  await assert.rejects(createRoomPaid(db, { ...base, capacity: 4, humans: 4 }), WalletError);
  assert.equal(db.data.has('rooms/ROOM1'), false);
});
