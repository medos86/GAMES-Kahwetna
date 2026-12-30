// Places par jeu (#2359) : règles serveur et parité avec le client.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { GAME_SEATS, defaultCapacity, isValidSeating, expectedHumans, seatsOf, freeSeat } = require('../seats');

test('les places par jeu sont les mêmes côté client (Dart) et serveur', () => {
  const dart = fs.readFileSync(path.join(__dirname, '..', '..', 'lib/core/multiplayer/online_game.dart'), 'utf8');
  const block = dart.match(/kGameSeatCounts = \{([\s\S]*?)\};/);
  assert.ok(block, 'kGameSeatCounts introuvable');
  const client = Object.fromEntries(
    [...block[1].matchAll(/'(\w+)': \[([\d, ]+)\]/g)].map((m) => [m[1], m[2].split(',').map(Number)]),
  );
  assert.deepEqual(client, GAME_SEATS);
});

test('valeurs par défaut et validation', () => {
  assert.equal(defaultCapacity('chkobba'), 2);
  assert.equal(defaultCapacity('coinche'), 4);
  assert.equal(defaultCapacity('inconnu'), 2);
  assert.equal(isValidSeating('rami', 4, 2), true);
  assert.equal(isValidSeating('rami', 3, 3), true);
  assert.equal(isValidSeating('chkobba', 4, 4), false);
  assert.equal(isValidSeating('rami', 4, 1), false);
  assert.equal(isValidSeating('rami', 3, 4), false);
  assert.equal(isValidSeating('rami', 4, 2.5), false);
  assert.equal(isValidSeating('inconnu', 2, 2), false);
});

test('salle ancienne : 2 humains, sièges par ordre d arrivée', () => {
  assert.equal(expectedHumans({ players: ['a'] }), 2);
  assert.deepEqual(seatsOf({ players: ['a', 'b'] }), { a: 0, b: 1 });
});

test('siège libre : le plus petit, ou null si complet', () => {
  assert.equal(freeSeat({ a: 0, b: 2 }, 4), 1);
  assert.equal(freeSeat({ a: 0, b: 1 }, 2), null);
});
