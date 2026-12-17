// Index des demandes envoyées (annulation par l'expéditeur) : requête sur le groupe « incoming ».
// Lancé par `node --test functions/test/*.test.js`.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

test('index de groupe de collections sur incoming.fromUid', () => {
  const file = JSON.parse(fs.readFileSync(path.join(__dirname, '../../firestore/firestore.indexes.json'), 'utf8'));
  const override = file.fieldOverrides.find((o) => o.collectionGroup === 'incoming' && o.fieldPath === 'fromUid');
  assert.ok(override, 'fieldOverride incoming.fromUid absent');
  assert.deepEqual(override.indexes, [{ order: 'ASCENDING', queryScope: 'COLLECTION_GROUP' }]);
});
