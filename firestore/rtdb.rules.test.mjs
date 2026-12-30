// Tests des règles Realtime Database des coups et de la révélation (issue #2123).
// Lancés contre l'émulateur de base de données (port 9000 par défaut) :
//   ./firestore/node_modules/.bin/firebase emulators:exec --only firestore,database "npm test --prefix firestore"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { get, ref, remove, set } from 'firebase/database';

const [host, port] = (process.env.DATABASE_EMULATOR_HOST ?? '127.0.0.1:9000').split(':');

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'kahwetne-test',
    database: {
      host,
      port: Number(port),
      rules: readFileSync(new URL('../database.rules.json', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearDatabase();
  // Salle « ROOM1 » : alice et bob en sont membres, mallory non.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await set(ref(ctx.database(), 'members/ROOM1'), { alice: true, bob: true });
  });
});

const validMove = { index: 0, playerId: 'p1', cardId: 'epees-7', auto: false };
const validReveal = { index: 1, playerId: 'p1', cardId: 'epees-7' };

describe('coups (moves)', () => {
  it('un membre lit les coups de sa salle', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), 'moves/ROOM1/000000'), validMove);
    });
    const db = env.authenticatedContext('alice').database();
    await assertSucceeds(get(ref(db, 'moves/ROOM1')));
  });

  it('un non-membre ne lit pas les coups', async () => {
    const db = env.authenticatedContext('mallory').database();
    await assertFails(get(ref(db, 'moves/ROOM1')));
  });

  it('un membre écrit un coup valide', async () => {
    const db = env.authenticatedContext('alice').database();
    await assertSucceeds(set(ref(db, 'moves/ROOM1/000000'), validMove));
  });

  it('un coup déjà écrit ne peut pas être réécrit', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), 'moves/ROOM1/000000'), validMove);
    });
    const db = env.authenticatedContext('bob').database();
    await assertFails(set(ref(db, 'moves/ROOM1/000000'), { ...validMove, cardId: 'coupes-1' }));
  });

  it('un coup mal formé est refusé', async () => {
    const db = env.authenticatedContext('alice').database();
    await assertFails(set(ref(db, 'moves/ROOM1/000000'), { ...validMove, index: 'zero' }));
  });

  it('un non-membre n écrit pas de coup', async () => {
    const db = env.authenticatedContext('mallory').database();
    await assertFails(set(ref(db, 'moves/ROOM1/000000'), validMove));
  });
});

describe('coups de Domino (domino_moves)', () => {
  const validDomino = { index: 0, playerId: 'p1', kind: 'pass' };

  it('un membre lit les coups de Domino de sa salle', async () => {
    const db = env.authenticatedContext('bob').database();
    await assertSucceeds(get(ref(db, 'domino_moves/ROOM1')));
  });

  it('un non-membre ne lit pas les coups de Domino', async () => {
    const db = env.authenticatedContext('mallory').database();
    await assertFails(get(ref(db, 'domino_moves/ROOM1')));
  });

  it('un membre écrit un coup de Domino valide', async () => {
    const db = env.authenticatedContext('alice').database();
    await assertSucceeds(set(ref(db, 'domino_moves/ROOM1/000000'), validDomino));
  });

  it('un coup de Domino ne peut pas être réécrit', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), 'domino_moves/ROOM1/000000'), validDomino);
    });
    const db = env.authenticatedContext('alice').database();
    await assertFails(set(ref(db, 'domino_moves/ROOM1/000000'), { ...validDomino, kind: 'draw' }));
  });

  it('un non-membre n écrit pas de coup de Domino', async () => {
    const db = env.authenticatedContext('mallory').database();
    await assertFails(set(ref(db, 'domino_moves/ROOM1/000000'), validDomino));
  });
});

describe('révélation (reveal)', () => {
  it('un membre publie la révélation', async () => {
    const db = env.authenticatedContext('alice').database();
    await assertSucceeds(set(ref(db, 'reveal/ROOM1'), validReveal));
  });

  it('un membre efface la révélation', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), 'reveal/ROOM1'), validReveal);
    });
    const db = env.authenticatedContext('bob').database();
    await assertSucceeds(remove(ref(db, 'reveal/ROOM1')));
  });

  it('un non-membre ne publie pas de révélation', async () => {
    const db = env.authenticatedContext('mallory').database();
    await assertFails(set(ref(db, 'reveal/ROOM1'), validReveal));
  });
});

describe('donne (deal) et accords (acks)', () => {
  it('un membre écrit sa propre donne', async () => {
    const db = env.authenticatedContext('alice').database();
    await assertSucceeds(set(ref(db, 'deal/ROOM1/alice/commitment'), 'abc'));
  });

  it('un joueur n écrit pas la donne d un autre', async () => {
    const db = env.authenticatedContext('bob').database();
    await assertFails(set(ref(db, 'deal/ROOM1/alice/commitment'), 'abc'));
  });

  it('un engagement ne peut pas être changé', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), 'deal/ROOM1/alice'), { commitment: 'abc' });
    });
    const db = env.authenticatedContext('alice').database();
    await assertFails(set(ref(db, 'deal/ROOM1/alice/commitment'), 'xyz'));
  });

  it('un membre lit la donne de sa salle', async () => {
    const db = env.authenticatedContext('bob').database();
    await assertSucceeds(get(ref(db, 'deal/ROOM1')));
  });

  it('un membre accepte la manche en son nom', async () => {
    const db = env.authenticatedContext('alice').database();
    await assertSucceeds(set(ref(db, 'acks/ROOM1/1_alice'), { round: 1, playerId: 'alice' }));
  });

  it('un membre ne peut pas accepter au nom d un autre', async () => {
    const db = env.authenticatedContext('bob').database();
    await assertFails(set(ref(db, 'acks/ROOM1/1_alice'), { round: 1, playerId: 'alice' }));
  });

  it('un accord ne peut pas être réécrit', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), 'acks/ROOM1/1_alice'), { round: 1, playerId: 'alice' });
    });
    const db = env.authenticatedContext('alice').database();
    await assertFails(set(ref(db, 'acks/ROOM1/1_alice'), { round: 1, playerId: 'alice' }));
  });
});

describe('liste des membres (members)', () => {
  it('un joueur ne peut pas s ajouter à une salle', async () => {
    const db = env.authenticatedContext('mallory').database();
    await assertFails(set(ref(db, 'members/ROOM1/mallory'), true));
  });
});

describe('coups au format commun (game_moves)', () => {
  const valid = {
    index: 0,
    playerId: 'alice',
    seat: 0,
    kind: 'pass',
    payload: '{}',
    auto: false,
  };
  const path = 'game_moves/ROOM1/000000';
  const as = (uid) => env.authenticatedContext(uid).database();

  it('un membre écrit puis lit un coup', async () => {
    await assertSucceeds(set(ref(as('alice'), path), valid));
    await assertSucceeds(get(ref(as('bob'), 'game_moves/ROOM1')));
  });

  it('un non-membre ne lit ni n écrit', async () => {
    await assertFails(get(ref(as('mallory'), 'game_moves/ROOM1')));
    await assertFails(set(ref(as('mallory'), path), { ...valid, playerId: 'mallory' }));
  });

  it('un index déjà pris est refusé', async () => {
    await assertSucceeds(set(ref(as('alice'), path), valid));
    await assertFails(set(ref(as('bob'), path), { ...valid, playerId: 'bob' }));
  });

  it('un coup écrit ne peut pas être effacé', async () => {
    await assertSucceeds(set(ref(as('alice'), path), valid));
    await assertFails(remove(ref(as('alice'), path)));
  });

  it('on ne signe pas un coup du nom d un autre', async () => {
    await assertFails(set(ref(as('bob'), path), valid));
  });

  it('un coup mal formé est refusé', async () => {
    const db = as('alice');
    await assertFails(set(ref(db, path), { ...valid, seat: 4 }));
    await assertFails(set(ref(db, path), { ...valid, payload: 'x'.repeat(2001) }));
    await assertFails(set(ref(db, path), { ...valid, extra: 1 }));
    await assertFails(set(ref(db, 'game_moves/ROOM1/1'), valid));
  });
});
