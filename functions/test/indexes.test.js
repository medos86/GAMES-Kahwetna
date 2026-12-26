// Chaque requête collectionGroup filtrée exige un index « COLLECTION_GROUP » :
// sans lui, deleteAccount échoue en production (l'émulateur et les faux ne le voient pas).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..', '..');
const read = (file) => fs.readFileSync(path.join(root, file), 'utf8');

function groupQueries() {
  const dir = path.join(root, 'functions');
  const pattern = /collectionGroup\('(\w+)'\)\s*\.where\('(\w+)'/g;
  return fs
    .readdirSync(dir)
    .filter((f) => f.endsWith('.js'))
    .flatMap((f) => [...read(`functions/${f}`).matchAll(pattern)])
    .map(([, group, field]) => ({ group, field }));
}

test('chaque requête collectionGroup a son index', () => {
  const { fieldOverrides } = JSON.parse(read('firestore/firestore.indexes.json'));
  const queries = groupQueries();
  assert.ok(queries.length >= 2);
  for (const { group, field } of queries) {
    const override = fieldOverrides.find((o) => o.collectionGroup === group && o.fieldPath === field);
    assert.ok(
      override?.indexes.some((i) => i.queryScope === 'COLLECTION_GROUP' && i.order === 'ASCENDING'),
      `index COLLECTION_GROUP manquant : ${group}.${field}`,
    );
  }
});

test('le workflow de déploiement envoie les index', () => {
  assert.match(read('.github/workflows/deploy-firebase.yml'), /--only [\w:,]*firestore:indexes/);
});
