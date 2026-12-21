// Tests de création et adhésion payées (issue #1905). Lancés par `node --test functions/test`.
const test = require('node:test');
const assert = require('node:assert/strict');
const { PricingError: _PE } = require('../pricing');
const { isOnlineGameId, createRoomPaid, joinRoomPaid, cancelRoomPaid, declineRoomPaid, releaseHoldsForRooms, decideJoin, isValidRoomCode, WalletError } = require('../rooms');

const NOW = Date.parse('2026-12-17T08:00:00+01:00');

/// Référence de document avec sous-collections ; un id est généré si absent (historique).
let autoIds = 0;
function docPath(base) {
  return (id) => {
    const docId = id ?? `auto${++autoIds}`;
    const path = `${base}/${docId}`;
    return { path, collection: (sub) => ({ doc: docPath(`${path}/${sub}`) }) };
  };
}

/// Faux Firestore : transactions exécutées l'une après l'autre (comme un verrou Firestore).
function fakeDb() {
  const data = new Map();
  let queue = Promise.resolve();
  // Requêtes where (une seule, sur un champ égal), pour les sous-collections.
  const fieldOf = (v, field) => field.split('.').reduce((o, k) => o?.[k], v);
  const whereOn = (base) => (field, _op, value) => {
    const run = async () => {
      const docs = [...data.entries()]
        .filter(([key, v]) => key.startsWith(`${base}/`) && !key.slice(base.length + 1).includes('/') && fieldOf(v, field) === value)
        .map(([key, v]) => ({ id: key.slice(base.length + 1), ref: { id: key.slice(base.length + 1) }, data: () => v }));
      return { empty: docs.length === 0, docs };
    };
    return { get: run, limit: () => ({ get: run }) };
  };
  const docWithWhere = (base) => {
    const ref = docPath(base);
    return (id) => {
      const r = ref(id);
      return { ...r, collection: (sub) => ({ doc: docPath(`${r.path}/${sub}`), where: whereOn(`${r.path}/${sub}`) }) };
    };
  };
  return {
    data,
    collection: (name) => ({ doc: docWithWhere(name), where: whereOn(name) }),
    runTransaction: (fn) => {
      const run = queue.then(() => {
        const writes = [];
        const tx = {
          get: async (ref) => ({
            exists: data.has(ref.path),
            data: () => data.get(ref.path),
          }),
          set: (ref, value) => writes.push(() => data.set(ref.path, value)),
          update: (ref, patch) => writes.push(() => data.set(ref.path, { ...data.get(ref.path), ...patch })),
          delete: (ref) => writes.push(() => data.delete(ref.path)),
        };
        return fn(tx).then((result) => {
          writes.forEach((w) => w()); // Écritures appliquées seulement si la transaction réussit.
          return result;
        });
      });
      queue = run.catch(() => {});
      return run;
    },
  };
}

const withCoins = (db, uid, balance) => db.data.set(`wallets/${uid}`, { balance, adsToday: 0, lastAdDate: null });

const create = (db, code, uid, extra = {}) =>
  createRoomPaid(db, { code, uid, playerId: `${uid}-id`, name: uid, now: NOW, createdAt: 'TS', ...extra });
const join = (db, code, uid, extra = {}) =>
  joinRoomPaid(db, { code, uid, playerId: `${uid}-id`, name: uid, now: NOW, ...extra });

test('décision de jonction : miroir de decideJoin (Dart)', () => {
  assert.equal(decideJoin(null, 'a'), 'notFound');
  assert.equal(decideJoin(['a'], 'a'), 'rejoined');
  assert.equal(decideJoin(['a', 'b'], 'c'), 'full');
  assert.equal(decideJoin(['a'], 'b'), 'joined');
});

test('code de salle : même règle que le client', () => {
  assert.equal(isValidRoomCode(' ab3c '), true);
  assert.equal(isValidRoomCode('ABC'), false);
  assert.equal(isValidRoomCode('ABCDEFG'), false);
  assert.equal(isValidRoomCode('AB0C'), false); // 0 exclu de l'alphabet
});

test('créer une salle réserve 10 pièces sans débiter et écrit la salle', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  const res = await create(db, 'ROOM1', 'alice');
  assert.equal(res.outcome, 'created');
  assert.equal(res.balance, 30);
  assert.deepEqual(db.data.get('wallets/alice').hold, { amount: 10, roomId: 'ROOM1', until: NOW + 60_000 });
  assert.equal(db.data.get('wallets/alice').balance, 30);
  assert.deepEqual(db.data.get('rooms/ROOM1'), {
    players: ['alice'],
    playerIds: ['alice-id'],
    names: ['alice'],
    status: 'waiting',
    createdAt: 'TS',
    gameId: 'chkobba',
    target: 11,
    cost: 10,
    payAll: false,
  });
  assert.equal(db.data.has('entries/ROOM1_alice'), false);
});

test('envoi refusé si une réservation active existe déjà', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM1', 'alice');
  await assert.rejects(create(db, 'ROOM2', 'alice'), WalletError);
  assert.equal(db.data.has('rooms/ROOM2'), false);
  assert.equal(db.data.get('wallets/alice').hold.roomId, 'ROOM1');
});

test('réservation expirée ignorée : un nouvel envoi réussit', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', {
    balance: 30, adsToday: 0, lastAdDate: null,
    hold: { amount: 10, roomId: 'OLD', until: NOW - 1 },
  });
  const res = await create(db, 'ROOM1', 'alice');
  assert.equal(res.outcome, 'created');
  assert.equal(db.data.get('wallets/alice').hold.roomId, 'ROOM1');
});

test('solde couvert seulement par la réservation : envoi refusé', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 9);
  await assert.rejects(create(db, 'ROOM1', 'alice'), WalletError);
  assert.equal(db.data.has('rooms/ROOM1'), false);
});

test('créer sans assez de pièces : rien n\'est écrit', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 9);
  await assert.rejects(create(db, 'ROOM1', 'alice'), WalletError);
  assert.equal(db.data.has('rooms/ROOM1'), false);
  assert.equal(db.data.get('wallets/alice').balance, 9);
});

test('code déjà pris : aucun débit', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM1', 'alice');
  const res = await create(db, 'ROOM1', 'bob');
  assert.equal(res.outcome, 'taken');
  assert.equal(db.data.get('wallets/bob').balance, 30);
});

test('rejoindre une salle à une place libre débite et ajoute le joueur', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM1', 'alice');
  const res = await join(db, 'ROOM1', 'bob');
  assert.equal(res.outcome, 'joined');
  assert.equal(res.balance, 20);
  assert.equal(db.data.get('wallets/alice').balance, 20);
  assert.equal(db.data.get('wallets/alice').hold, null);
  const room = db.data.get('rooms/ROOM1');
  assert.deepEqual(room.players, ['alice', 'bob']);
  assert.equal(room.status, 'playing');
  assert.deepEqual(room.names, ['alice', 'bob']);
});

test('départ payé : chaque joueur voit une ligne d historique de -10 pour la salle', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM1', 'alice');
  await join(db, 'ROOM1', 'bob');
  const rows = [...db.data.entries()]
    .filter(([path]) => path.includes('/ledger/'))
    .map(([path, value]) => ({ path, ...value }));
  assert.equal(rows.length, 2);
  for (const row of rows) {
    assert.equal(row.type, 'entry');
    assert.equal(row.amount, -10);
    assert.equal(row.roomId, 'ROOM1');
    assert.equal(row.createdAt, NOW);
  }
  assert.deepEqual(rows.map((r) => r.path.split('/')[1]).sort(), ['alice', 'bob']);
  assert.equal(rows.find((r) => r.path.startsWith('wallets/bob')).balance, 20);
  assert.equal(rows.find((r) => r.path.startsWith('wallets/alice')).balance, 20);
});

test('rejoindre sans assez de pièces : le joueur n\'entre pas', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 5);
  await create(db, 'ROOM1', 'alice');
  await assert.rejects(join(db, 'ROOM1', 'bob'), WalletError);
  assert.deepEqual(db.data.get('rooms/ROOM1').players, ['alice']);
  assert.equal(db.data.get('wallets/bob').balance, 5);
  assert.equal(db.data.get('wallets/alice').balance, 30);
  assert.equal(db.data.get('rooms/ROOM1').status, 'waiting');
});

test('revenir dans sa salle ne débite pas une seconde fois', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM1', 'alice');
  const res = await join(db, 'ROOM1', 'alice');
  assert.equal(res.outcome, 'rejoined');
  assert.equal(db.data.get('wallets/alice').balance, 30);
});

test('salle pleine ou inexistante : aucun débit', async () => {
  const db = fakeDb();
  withCoins(db, 'carol', 30);
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM1', 'alice');
  await join(db, 'ROOM1', 'bob');
  assert.equal((await join(db, 'ROOM1', 'carol')).outcome, 'full');
  assert.equal((await join(db, 'NOPE', 'carol')).outcome, 'notFound');
  assert.equal(db.data.get('wallets/carol').balance, 30);
});

test('deux joueurs pour la dernière place : un seul entre, l\'autre n\'est pas débité', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 10);
  withCoins(db, 'carol', 10);
  await create(db, 'ROOM1', 'alice');
  const results = await Promise.all([join(db, 'ROOM1', 'bob'), join(db, 'ROOM1', 'carol')]);
  const outcomes = results.map((r) => r.outcome).sort();
  assert.deepEqual(outcomes, ['full', 'joined']);
  assert.equal(db.data.get('rooms/ROOM1').players.length, 2);
  assert.equal(db.data.get('wallets/carol').balance, 10);
});

test('départ refusé si l\'expéditeur n\'a plus assez : la salle reste en attente, rien n\'est débité', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', { balance: 5, adsToday: 0, lastAdDate: null, hold: { amount: 10, roomId: 'ROOM1', until: NOW + 60_000 } });
  db.data.set('rooms/ROOM1', { players: ['alice'], playerIds: ['a'], names: ['alice'], status: 'waiting', createdAt: 'TS' });
  withCoins(db, 'bob', 30);
  await assert.rejects(join(db, 'ROOM1', 'bob'), (err) => err instanceof WalletError && /Ton ami n'a plus assez/.test(err.message));
  assert.equal(db.data.get('rooms/ROOM1').status, 'waiting');
  assert.equal(db.data.get('wallets/alice').hold.roomId, 'ROOM1');
  assert.equal(db.data.get('wallets/bob').balance, 30);
});

test('la réservation d\'une autre salle n\'est pas levée au départ', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM1', 'alice');
  db.data.set('wallets/alice', { ...db.data.get('wallets/alice'), hold: { amount: 10, roomId: 'OTHER', until: NOW + 60_000 } });
  await join(db, 'ROOM1', 'bob');
  assert.equal(db.data.get('wallets/alice').hold.roomId, 'OTHER');
});

test('aucune écriture dans la collection entries', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM1', 'alice');
  await join(db, 'ROOM1', 'bob');
  assert.equal([...db.data.keys()].some((k) => k.startsWith('entries/')), false);
});

test('annulation : un joueur supprime la salle et libère la réservation du même code (#1965)', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM1', 'alice');
  assert.ok(db.data.get('wallets/alice').hold);
  const res = await cancelRoomPaid(db, { code: 'ROOM1', uid: 'alice' });
  assert.equal(res.outcome, 'cancelled');
  assert.equal(db.data.has('rooms/ROOM1'), false);
  assert.equal(db.data.get('wallets/alice').hold, null);
});

test('annulation : une réservation d\'une autre salle est conservée', async () => {
  const db = fakeDb();
  db.data.set('rooms/ROOM1', { players: ['alice'], status: 'waiting' });
  db.data.set('wallets/alice', { balance: 30, adsToday: 0, lastAdDate: null, hold: { amount: 10, roomId: 'OTHER', until: NOW + 60_000 } });
  await cancelRoomPaid(db, { code: 'ROOM1', uid: 'alice' });
  assert.equal(db.data.get('wallets/alice').hold.roomId, 'OTHER');
});

test('annulation : le destinataire d\'une invitation vers la salle peut refuser', async () => {
  const db = fakeDb();
  db.data.set('rooms/ROOM1', { players: ['alice'], status: 'waiting' });
  db.data.set('users/bob/invites/alice_chkobba', { fromUid: 'alice', roomId: 'ROOM1' });
  const res = await cancelRoomPaid(db, { code: 'ROOM1', uid: 'bob' });
  assert.equal(res.outcome, 'cancelled');
  assert.equal(db.data.has('rooms/ROOM1'), false);
});

test('annulation tardive : une partie déjà lancée n\'est jamais supprimée', async () => {
  const db = fakeDb();
  db.data.set('rooms/ROOM1', { players: ['alice', 'bob'], status: 'playing' });
  const res = await cancelRoomPaid(db, { code: 'ROOM1', uid: 'alice' });
  assert.equal(res.outcome, 'started');
  assert.equal(db.data.has('rooms/ROOM1'), true);
});

test('annulation : un inconnu ne peut pas supprimer la salle', async () => {
  const db = fakeDb();
  db.data.set('rooms/ROOM1', { players: ['alice'], status: 'waiting' });
  const res = await cancelRoomPaid(db, { code: 'ROOM1', uid: 'mallory' });
  assert.equal(res.outcome, 'forbidden');
  assert.equal(db.data.has('rooms/ROOM1'), true);
});

test('annulation : salle absente', async () => {
  const db = fakeDb();
  assert.equal((await cancelRoomPaid(db, { code: 'NOPE', uid: 'alice' })).outcome, 'notFound');
});

// Refus du destinataire (#1975) : la salle reste marquée, la réservation de l'expéditeur est levée.
test('refus : la salle reste, marquée declined, et la réservation de l\'expéditeur est levée', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM1', 'alice');
  db.data.set('users/bob/invites/alice_chkobba', { fromUid: 'alice', roomId: 'ROOM1' });
  assert.ok(db.data.get('wallets/alice').hold);
  const res = await declineRoomPaid(db, { code: 'ROOM1', uid: 'bob' });
  assert.equal(res.outcome, 'declined');
  assert.equal(db.data.get('rooms/ROOM1').declined, true);
  assert.equal(db.data.get('wallets/alice').hold, null);
});

test('refus : sans invitation vers la salle, rien n\'est écrit', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM1', 'alice');
  const res = await declineRoomPaid(db, { code: 'ROOM1', uid: 'mallory' });
  assert.equal(res.outcome, 'forbidden');
  assert.equal(db.data.get('rooms/ROOM1').declined, undefined);
  assert.ok(db.data.get('wallets/alice').hold);
});

test('refus : une réservation d\'une autre salle est conservée', async () => {
  const db = fakeDb();
  db.data.set('rooms/ROOM1', { players: ['alice'], status: 'waiting' });
  db.data.set('users/bob/invites/alice_chkobba', { fromUid: 'alice', roomId: 'ROOM1' });
  db.data.set('wallets/alice', { balance: 30, adsToday: 0, lastAdDate: null, hold: { amount: 10, roomId: 'OTHER', until: NOW + 60_000 } });
  await declineRoomPaid(db, { code: 'ROOM1', uid: 'bob' });
  assert.equal(db.data.get('wallets/alice').hold.roomId, 'OTHER');
});

test('refus : salle déjà démarrée, pas de refus possible', async () => {
  const db = fakeDb();
  db.data.set('rooms/ROOM1', { players: ['alice', 'bob'], status: 'playing' });
  db.data.set('users/bob/invites/alice_chkobba', { fromUid: 'alice', roomId: 'ROOM1' });
  const res = await declineRoomPaid(db, { code: 'ROOM1', uid: 'bob' });
  assert.equal(res.outcome, 'notWaiting');
  assert.equal(db.data.get('rooms/ROOM1').declined, undefined);
});

test('refus : salle absente', async () => {
  const db = fakeDb();
  db.data.set('users/bob/invites/alice_chkobba', { fromUid: 'alice', roomId: 'NOPE' });
  assert.equal((await declineRoomPaid(db, { code: 'NOPE', uid: 'bob' })).outcome, 'notFound');
});

// Nettoyage des salles supprimées (#1979) : les réservations qui y pointent sont levées.
test('nettoyage : lève la réservation pointant vers une salle supprimée seulement', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', { balance: 30, hold: { amount: 10, roomId: 'OLD1', until: NOW + 60_000 } });
  db.data.set('wallets/bob', { balance: 30, hold: { amount: 10, roomId: 'KEEP', until: NOW + 60_000 } });
  const n = await releaseHoldsForRooms(db, ['OLD1']);
  assert.equal(n, 1);
  assert.equal(db.data.get('wallets/alice').hold, null);
  assert.equal(db.data.get('wallets/bob').hold.roomId, 'KEEP');
});

test('nettoyage : sans réservation liée, rien à faire', async () => {
  const db = fakeDb();
  db.data.set('wallets/alice', { balance: 30, hold: null });
  assert.equal(await releaseHoldsForRooms(db, ['OLD1']), 0);
});

test('createRoomPaid écrit le jeu demandé dans la salle (#2057)', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM1', 'alice', { gameId: 'domino', target: 50 });
  assert.equal(db.data.get('rooms/ROOM1').gameId, 'domino');
});

test('isOnlineGameId accepte Chkobba et Domino, refuse le reste (#2057)', () => {
  assert.equal(isOnlineGameId('chkobba'), true);
  assert.equal(isOnlineGameId('domino'), true);
  assert.equal(isOnlineGameId('ludo'), false);
  assert.equal(isOnlineGameId(undefined), false);
});

test('salle Domino : défaut 50 pts, 10 pièces par joueur', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM9', 'alice', { gameId: 'domino' });
  assert.equal(db.data.get('rooms/ROOM9').target, 50);
  assert.equal(db.data.get('rooms/ROOM9').cost, 10);
});

test('objectif 21 Chkobba : réserve 20 pièces et écrit le coût dans la salle', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  const res = await create(db, 'ROOM2', 'alice', { target: 21 });
  assert.equal(res.outcome, 'created');
  assert.equal(db.data.get('wallets/alice').hold.amount, 20);
  assert.equal(db.data.get('rooms/ROOM2').cost, 20);
  assert.equal(db.data.get('rooms/ROOM2').target, 21);
});

test('objectif 21 : solde de 15 insuffisant, rien n\'est écrit', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 15);
  await assert.rejects(create(db, 'ROOM2', 'alice', { target: 21 }), (err) => err instanceof WalletError);
  assert.equal(db.data.has('rooms/ROOM2'), false);
});

test('objectif inconnu : refusé avant toute écriture', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await assert.rejects(create(db, 'ROOM3', 'alice', { target: 15 }), (err) => err instanceof _PE);
  assert.equal(db.data.has('rooms/ROOM3'), false);
  assert.equal(db.data.get('wallets/alice').hold, undefined);
});

test('domino 100 points : réserve 20, et l adversaire paie 20 à l entrée', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 50);
  withCoins(db, 'bob', 25);
  await create(db, 'ROOM4', 'alice', { gameId: 'domino', target: 100 });
  const res = await join(db, 'ROOM4', 'bob');
  assert.equal(res.outcome, 'joined');
  assert.equal(db.data.get('wallets/alice').balance, 30);
  assert.equal(db.data.get('wallets/bob').balance, 5);
});

test('objectif 21 : l adversaire paie 20 et pas 10 à l entrée', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM5', 'alice', { target: 21 });
  await join(db, 'ROOM5', 'bob');
  assert.equal(db.data.get('wallets/alice').balance, 10);
  assert.equal(db.data.get('wallets/bob').balance, 10);
});

test('invitant qui paie tout : réserve 20 pour un 11 points', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  const res = await create(db, 'ROOM6', 'alice', { payAll: true });
  assert.equal(res.outcome, 'created');
  assert.equal(db.data.get('wallets/alice').hold.amount, 20);
  assert.equal(db.data.get('rooms/ROOM6').payAll, true);
});

test('invitant qui paie tout : solde de 15 insuffisant pour 20, rien n\'est écrit', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 15);
  await assert.rejects(create(db, 'ROOM6', 'alice', { payAll: true }), (err) => err instanceof WalletError);
  assert.equal(db.data.has('rooms/ROOM6'), false);
});

test('invité à 0 pièce rejoint une partie payée par l invitant, sans débit', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 0);
  await create(db, 'ROOM6', 'alice', { payAll: true });
  const res = await join(db, 'ROOM6', 'bob');
  assert.equal(res.outcome, 'joined');
  assert.equal(res.balance, 0);
  assert.equal(db.data.get('wallets/alice').balance, 10);
  assert.equal(db.data.get('wallets/alice').hold, null);
  assert.deepEqual(db.data.get('rooms/ROOM6').players, ['alice', 'bob']);
});

test('invitant qui paie tout : une seule ligne d historique, -20 pour l invitant', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 0);
  await create(db, 'ROOM6', 'alice', { payAll: true });
  await join(db, 'ROOM6', 'bob');
  const rows = [...db.data.entries()].filter(([p]) => p.includes('/ledger/')).map(([p, v]) => ({ p, ...v }));
  assert.equal(rows.length, 1);
  assert.equal(rows[0].p.split('/')[1], 'alice');
  assert.equal(rows[0].amount, -20);
});

test('invitant qui paie tout : refus de l invité lève la réservation de 20, rien débité', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  await create(db, 'ROOM7', 'alice', { payAll: true });
  db.data.set('users/bob/invites/alice_chkobba', { fromUid: 'alice', roomId: 'ROOM7' });
  await declineRoomPaid(db, { code: 'ROOM7', uid: 'bob' });
  assert.equal(db.data.get('wallets/alice').hold, null);
  assert.equal(db.data.get('wallets/alice').balance, 30);
});

test('partage habituel (payAll absent) : chacun réserve et paie 10, inchangé', async () => {
  const db = fakeDb();
  withCoins(db, 'alice', 30);
  withCoins(db, 'bob', 30);
  await create(db, 'ROOM8', 'alice');
  assert.equal(db.data.get('wallets/alice').hold.amount, 10);
  await join(db, 'ROOM8', 'bob');
  assert.equal(db.data.get('wallets/bob').balance, 20);
});
