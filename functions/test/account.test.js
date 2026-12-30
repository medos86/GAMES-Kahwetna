// Tests de la suppression de compte (issue #1743). Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { deleteAccountData } = require('../account');

/// Faux Firestore : un magasin chemin -> champs, avec les requêtes utilisées par account.js.
class FakeDb {
  constructor(docs) {
    this.store = new Map(Object.entries(docs));
  }

  doc(path) {
    return new DocRef(this, path);
  }

  collection(path) {
    return new Query(this, (p) => parentOf(p) === path, [], path);
  }

  collectionGroup(name) {
    return new Query(this, (p) => parentName(p) === name);
  }

  batch() {
    const ops = [];
    return {
      delete: (ref) => ops.push(ref.path),
      commit: async () => ops.forEach((p) => this.store.delete(p)),
    };
  }
}

class DocRef {
  constructor(db, path) {
    this.db = db;
    this.path = path;
    this.id = path.split('/').pop();
    this.ref = this;
  }

  collection(name) {
    return this.db.collection(`${this.path}/${name}`);
  }
}

class Query {
  constructor(db, match, filters = [], path = null) {
    this.db = db;
    this.match = match;
    this.filters = filters;
    this.path = path;
  }

  doc(id) {
    return this.db.doc(`${this.path}/${id}`);
  }

  where(field, op, value) {
    return new Query(this.db, this.match, [...this.filters, { field, op, value }], this.path);
  }

  async get() {
    const docs = [...this.db.store.entries()]
      .filter(([path, data]) => this.match(path) && this.filters.every((f) => passes(data, f)))
      .map(([path, data]) => {
        const ref = new DocRef(this.db, path);
        return { id: ref.id, ref, data: () => data };
      });
    return { docs };
  }
}

function parentOf(path) {
  return path.split('/').slice(0, -1).join('/');
}

function parentName(path) {
  const parts = path.split('/');
  return parts[parts.length - 2];
}

function passes(data, { field, op, value }) {
  const actual = data[field];
  if (op === '==') return actual === value;
  if (op === 'array-contains') return Array.isArray(actual) && actual.includes(value);
  throw new Error(`opérateur non géré : ${op}`);
}

const alice = 'alice';
const bob = 'bob';
const carol = 'carol';

test('efface le profil, les données privées et les invitations reçues', async () => {
  const db = new FakeDb({
    'users/alice': {},
    'users/alice/private/prefs': { x: 1 },
    'users/alice/invites/bob_chkobba': { fromUid: bob },
    'users/bob': {},
  });
  await deleteAccountData(db, alice);
  assert.deepEqual([...db.store.keys()], ['users/bob']);
});

test('efface sa liste d\'amis et son entrée miroir chez chaque ami', async () => {
  const db = new FakeDb({
    'friends/alice/list/bob': { since: 1 },
    'friends/alice/list/carol': { since: 1 },
    'friends/bob/list/alice': { since: 1 },
    'friends/carol/list/alice': { since: 1 },
    'friends/bob/list/carol': { since: 1 },
  });
  await deleteAccountData(db, alice);
  assert.deepEqual([...db.store.keys()], ['friends/bob/list/carol']);
});

test('efface les blocages, les demandes reçues et envoyées', async () => {
  const db = new FakeDb({
    'blocks/alice/list/bob': {},
    'friendRequests/alice/incoming/bob': { fromUid: bob, toUid: alice },
    'friendRequests/carol/incoming/alice': { fromUid: alice, toUid: carol },
    'friendRequests/carol/incoming/bob': { fromUid: bob, toUid: carol },
  });
  await deleteAccountData(db, alice);
  assert.deepEqual([...db.store.keys()], ['friendRequests/carol/incoming/bob']);
});

test('efface les invitations envoyées et les codes d\'ami du joueur', async () => {
  const db = new FakeDb({
    'users/bob/invites/alice_chkobba': { fromUid: alice },
    'users/bob/invites/carol_chkobba': { fromUid: carol },
    'friendCodes/ABC123': { ownerUid: alice, active: true },
    'friendCodes/XYZ789': { ownerUid: carol, active: true },
  });
  await deleteAccountData(db, alice);
  assert.deepEqual(
    [...db.store.keys()].sort(),
    ['friendCodes/XYZ789', 'users/bob/invites/carol_chkobba'],
  );
});

test('efface les salles du joueur avec leurs sous-collections de jeu', async () => {
  const db = new FakeDb({
    'rooms/R1': { players: [alice, bob] },
    'rooms/R1/moves/m1': { by: alice },
    'rooms/R1/hands/alice': { cards: [] },
    'rooms/R1/domino_moves/0': { playerId: alice },
    'rooms/R1/acks/1_alice': { round: 1 },
    'rooms/R2': { players: [bob, carol] },
    'rooms/R2/moves/m1': { by: bob },
  });
  await deleteAccountData(db, alice);
  assert.deepEqual([...db.store.keys()].sort(), ['rooms/R2', 'rooms/R2/moves/m1']);
});

test('efface le portefeuille et son historique (ledger), sans toucher aux autres joueurs', async () => {
  const db = new FakeDb({
    'wallets/alice': { balance: 30 },
    'wallets/alice/ledger/l1': { type: 'ad', amount: 30 },
    'wallets/alice/ledger/l2': { type: 'entry', amount: -10 },
    'wallets/bob': { balance: 10 },
    'wallets/bob/ledger/l1': { type: 'ad', amount: 30 },
  });
  await deleteAccountData(db, alice);
  assert.deepEqual(
    [...db.store.keys()].sort(),
    ['wallets/bob', 'wallets/bob/ledger/l1'],
  );
});

test('renvoie le nombre de références traitées, sans erreur si le compte est vide', async () => {
  const db = new FakeDb({ 'users/bob': {} });
  // users/alice, wallets/alice et publicProfiles/alice sont visés même absents : la suppression d'un document absent est sans effet.
  assert.equal(await deleteAccountData(db, alice), 3);
  assert.equal(await deleteAccountData(db, alice), 3);
  assert.deepEqual([...db.store.keys()], ['users/bob']);
});

test('efface le pseudo public et les jetons FCM des appareils (issue #2187)', async () => {
  const db = new FakeDb({
    'publicProfiles/alice': { name: 'Ali' },
    'publicProfiles/bob': { name: 'Bob' },
    'users/alice/devices/tokA': { locale: 'fr' },
    'users/alice/devices/tokB': { locale: 'ar' },
    'users/bob/devices/tokC': { locale: 'fr' },
  });
  await deleteAccountData(db, alice);
  assert.deepEqual(
    [...db.store.keys()].sort(),
    ['publicProfiles/bob', 'users/bob/devices/tokC'],
  );
});

test('efface les réservations pseudo + tag du joueur, pas celles des autres', async () => {
  const db = new FakeDb({
    'pseudoTags/sami#4827': { ownerUid: 'alice' },
    'pseudoTags/sami#1093': { ownerUid: 'bob' },
  });
  await deleteAccountData(db, 'alice');
  assert.equal(db.store.has('pseudoTags/sami#4827'), false);
  assert.equal(db.store.has('pseudoTags/sami#1093'), true);
});
