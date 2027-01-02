// Tests des tarifs par objectif. Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { entryCostFor, targetsFor, defaultTargetFor, PricingError } = require('../pricing');

test('Chkobba : 11 points coûtent 10 pièces, 21 points coûtent 20 pièces', () => {
  assert.equal(entryCostFor('chkobba', 11), 10);
  assert.equal(entryCostFor('chkobba', 21), 20);
});

test('Domino : 50 points coûtent 10 pièces, 100 points coûtent 20 pièces', () => {
  assert.equal(entryCostFor('domino', 50), 10);
  assert.equal(entryCostFor('domino', 100), 20);
});

test('objectif accepté en texte (valeur venant d un formulaire)', () => {
  assert.equal(entryCostFor('chkobba', '21'), 20);
});

test('objectif non proposé : refusé, aucun prix par défaut', () => {
  assert.throws(() => entryCostFor('chkobba', 15), PricingError);
  assert.throws(() => entryCostFor('domino', 11), PricingError);
});

test('jeu inconnu : refusé', () => {
  assert.throws(() => entryCostFor('ludo', 11), (err) => err instanceof PricingError && err.code === 'invalid-argument');
});

test('objectifs proposés triés du plus court au plus long', () => {
  assert.deepEqual(targetsFor('chkobba'), [11, 21]);
  assert.deepEqual(targetsFor('domino'), [50, 100]);
  assert.deepEqual(targetsFor('ludo'), []);
});

test('objectif par défaut : 11 pour Chkobba, 50 pour Domino', () => {
  assert.equal(defaultTargetFor('chkobba'), 11);
  assert.equal(defaultTargetFor('domino'), 50);
  assert.throws(() => defaultTargetFor('ludo'), PricingError);
});

test('Coinche 1000/2000 et Rami 3/5 manches : 10 puis 20 pièces', () => {
  assert.deepEqual(targetsFor('coinche'), [1000, 2000]);
  assert.equal(entryCostFor('coinche', 2000), 20);
  assert.equal(entryCostFor('rami', 3), 10);
  assert.equal(entryCostFor('rami', 5), 20);
});
