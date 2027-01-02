// Salon à plusieurs (#2364). Lancé par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');

const { createLobby, joinLobby, leaveLobby, setLobbySeat, launchLobby, LOBBY_HOLD_MS } = require('../lobby');
const { joinRoomPaid, cancelRoomPaid, declineRoomPaid, WalletError } = require('../rooms');
const { fakeDb, withCoins, NOW } = require('./support/fake_db');

const who = (uid) => ({ uid, playerId: `${uid}-id`, name: uid });
const create = (db, extra = {}) =>
  createLobby(db, { code: 'SALON', ...who('a'), now: NOW, createdAt: 'TS', gameId: 'coinche', ...extra });
const join = (db, uid) => joinLobby(db, { code: 'SALON', ...who(uid), now: NOW });
const room = (db) => db.data.get('rooms/SALON');
const wallet = (db, uid) => db.data.get(`wallets/${uid}`);
const rich = (...uids) => {
  const db = fakeDb();
  for (const uid of uids) withCoins(db, uid, 30);
  return db;
};

test('entrer réserve sans débiter, sièges attribués dans l ordre', async () => {
  const db = rich('a', 'b', 'c');
  await create(db);
  assert.equal((await join(db, 'b')).seat, 1);
  assert.equal((await join(db, 'c')).seat, 2);
  assert.equal(room(db).status, 'waiting');
  for (const uid of ['a', 'b', 'c']) {
    assert.equal(wallet(db, uid).balance, 30);
    assert.deepEqual(wallet(db, uid).hold, { amount: 10, roomId: 'SALON', until: NOW + LOBBY_HOLD_MS });
  }
  assert.equal((await join(db, 'b')).outcome, 'rejoined');
});

test('un 5e joueur reçoit full', async () => {
  const db = rich('a', 'b', 'c', 'd', 'e');
  await create(db);
  for (const uid of ['b', 'c', 'd']) await join(db, uid);
  assert.equal((await join(db, 'e')).outcome, 'full');
  assert.equal(wallet(db, 'e').hold, undefined);
});

test('arrivées simultanées : des sièges distincts', async () => {
  const db = rich('a', 'b', 'c', 'd');
  await create(db);
  const seats = await Promise.all(['b', 'c', 'd'].map((uid) => join(db, uid)));
  assert.deepEqual(seats.map((r) => r.seat).sort(), [1, 2, 3]);
});

test('un refus ne détruit pas le salon', async () => {
  const db = rich('a', 'b');
  await create(db);
  db.data.set('users/b/invites/a_coinche', { roomId: 'SALON' });
  assert.equal((await declineRoomPaid(db, { code: 'SALON', uid: 'b' })).outcome, 'declined');
  assert.deepEqual(room(db).refused, ['b']);
  assert.equal(room(db).status, 'waiting');
  assert.equal(wallet(db, 'a').hold.roomId, 'SALON');
});

test('sortie d un invité : place et réservation libérées', async () => {
  const db = rich('a', 'b', 'c');
  await create(db, { payAll: true });
  await join(db, 'b');
  await join(db, 'c');
  assert.equal(wallet(db, 'a').hold.amount, 30);
  assert.equal(wallet(db, 'b').hold, undefined);
  assert.equal((await cancelRoomPaid(db, { code: 'SALON', uid: 'b' })).outcome, 'left');
  assert.deepEqual(room(db).players, ['a', 'c']);
  assert.deepEqual(room(db).names, ['a', 'c']);
  assert.deepEqual(room(db).seats, { a: 0, c: 2 });
  assert.equal(wallet(db, 'a').hold.amount, 20);
});

test('annulation par l hôte : salon supprimé, tout est libéré', async () => {
  const db = rich('a', 'b');
  await create(db);
  await join(db, 'b');
  assert.equal((await leaveLobby(db, { code: 'SALON', uid: 'a', now: NOW })).outcome, 'cancelled');
  assert.equal(room(db), undefined);
  assert.equal(wallet(db, 'a').hold, null);
  assert.equal(wallet(db, 'b').hold, null);
});

test('un étranger n annule pas le salon', async () => {
  const db = rich('a', 'z');
  await create(db);
  assert.equal((await cancelRoomPaid(db, { code: 'SALON', uid: 'z' })).outcome, 'forbidden');
  assert.ok(room(db));
});

test('une ancienne version ne rejoint pas un salon', async () => {
  const db = rich('a', 'b');
  await create(db);
  const old = await joinRoomPaid(db, { code: 'SALON', ...who('b'), now: NOW });
  assert.equal(old.outcome, 'notFound');
  const recent = await joinRoomPaid(db, { code: 'SALON', ...who('b'), now: NOW, lobby: true });
  assert.equal(recent.outcome, 'joined');
});

test('l hôte choisit les équipes : les sièges sont échangés', async () => {
  const db = rich('a', 'b', 'c');
  await create(db);
  await join(db, 'b');
  await join(db, 'c');
  const move = (uid, player, seat) => setLobbySeat(db, { code: 'SALON', uid, player, seat });
  assert.equal((await move('b', 'b', 2)).outcome, 'forbidden');
  assert.equal((await move('a', 'b', 4)).outcome, 'forbidden');
  assert.equal((await move('a', 'b', 2)).outcome, 'moved');
  assert.deepEqual(room(db).seats, { a: 0, b: 2, c: 1 });
});

test('lancement avec bots : débit unique et table complète', async () => {
  const db = rich('a', 'b');
  await create(db, { target: 2000 });
  await join(db, 'b');
  const launch = (bots) => launchLobby(db, { code: 'SALON', uid: 'a', bots, now: NOW, seed: 7 });
  assert.equal((await launch(false)).outcome, 'missingPlayers');
  assert.equal(wallet(db, 'a').balance, 30);
  const results = await Promise.all([launch(true), launch(true)]);
  assert.deepEqual(results.map((r) => r.outcome).sort(), ['launched', 'started']);
  assert.equal(wallet(db, 'a').balance, 10);
  assert.equal(wallet(db, 'b').balance, 10);
  assert.equal(wallet(db, 'a').hold, null);
  assert.equal(room(db).status, 'playing');
  assert.equal(room(db).humans, 2);
  assert.deepEqual(room(db).table, {
    game: 'coinche', seed: 7, players: ['a', 'b', '', ''], hostId: 'a', botLevel: 'moyen', target: 2000,
  });
});

test('je paie tout à 4 : seul l hôte est débité, les bots sont gratuits', async () => {
  const db = fakeDb();
  withCoins(db, 'a', 40);
  await create(db, { gameId: 'rami', target: 3, payAll: true });
  for (const uid of ['b', 'c', 'd']) await join(db, uid);
  await launchLobby(db, { code: 'SALON', uid: 'a', now: NOW, seed: 1 });
  assert.equal(wallet(db, 'a').balance, 0);
  assert.equal(room(db).table.rounds, 3);
});

test('solde insuffisant au lancement : rien n est débité', async () => {
  const db = rich('a', 'b');
  await create(db);
  await join(db, 'b');
  withCoins(db, 'b', 0);
  await assert.rejects(
    launchLobby(db, { code: 'SALON', uid: 'a', bots: true, now: NOW }),
    WalletError,
  );
  assert.equal(wallet(db, 'a').balance, 30);
  assert.equal(room(db).status, 'waiting');
});

test('hôte sans les moyens de payer un invité de plus : entrée refusée', async () => {
  const db = fakeDb();
  withCoins(db, 'a', 10);
  await create(db, { payAll: true });
  await assert.rejects(join(db, 'b'), /hôte/);
  assert.deepEqual(room(db).players, ['a']);
});

test('jeu, places ou niveau refusés', async () => {
  const db = rich('a');
  await assert.rejects(create(db, { gameId: 'chkobba', target: 11 }), WalletError);
  await assert.rejects(create(db, { capacity: 3 }), WalletError);
  await assert.rejects(create(db, { botLevel: 'x' }), WalletError);
});
