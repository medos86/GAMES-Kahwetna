// Tests de la vérification SSV (issue #1891). Clé de test générée à la volée.
const test = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const { verifySsvQuery } = require('../ssv');

const { privateKey, publicKey } = crypto.generateKeyPairSync('ec', { namedCurve: 'P-256' });
const pem = publicKey.export({ type: 'spki', format: 'pem' });
const KEYS = [{ keyId: 4242, pem }];

/// Construit une callback signée comme le réseau de pubs : paramètres triés, signature en fin.
function signedQuery(params, keyId = 4242, signer = privateKey) {
  const body = Object.keys(params).sort().map((k) => `${k}=${params[k]}`).join('&');
  const message = Buffer.from(`${body}`, 'utf8');
  const sig = crypto.sign('sha256', message, { key: signer, dsaEncoding: 'der' });
  return `${body}&signature=${sig.toString('base64url')}&key_id=${keyId}`;
}

const PARAMS = {
  ad_network: '5450213213286189855',
  ad_unit: '1234',
  reward_amount: '1',
  reward_item: 'coins',
  timestamp: '1798000000000',
  transaction_id: 'tx-abc',
  user_id: 'alice',
};

test('une callback signée par la clé du réseau est acceptée', () => {
  const parsed = verifySsvQuery(signedQuery(PARAMS), KEYS);
  assert.equal(parsed.user_id, 'alice');
  assert.equal(parsed.transaction_id, 'tx-abc');
});

test('un paramètre modifié après signature est refusé', () => {
  const q = signedQuery(PARAMS).replace('user_id=alice', 'user_id=bob');
  assert.equal(verifySsvQuery(q, KEYS), null);
});

test('une signature d\'une autre clé est refusée', () => {
  const other = crypto.generateKeyPairSync('ec', { namedCurve: 'P-256' }).privateKey;
  assert.equal(verifySsvQuery(signedQuery(PARAMS, 4242, other), KEYS), null);
});

test('un key_id inconnu est refusé', () => {
  assert.equal(verifySsvQuery(signedQuery(PARAMS, 9999), KEYS), null);
});

test('une requête sans signature est refusée', () => {
  assert.equal(verifySsvQuery('user_id=alice&transaction_id=tx', KEYS), null);
});
