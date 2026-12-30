// Tests des règles Firestore (issue #1342). Lancés contre l'émulateur :
//   ./firestore/node_modules/.bin/firebase emulators:exec --only firestore "npm test --prefix firestore"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, deleteField, doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc, serverTimestamp, Timestamp } from 'firebase/firestore';

const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080').split(':');

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'kahwetne-test',
    firestore: {
      host,
      port: Number(port),
      rules: readFileSync(new URL('./firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  // Données posées sans règles : salle « ROOM1 » pleine (alice et bob), salle « OPEN » à une place (alice).
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'rooms/ROOM1'), { players: ['alice', 'bob'], status: 'playing', turn: 'alice' });
    await setDoc(doc(db, 'rooms/ROOM1/hands/alice'), { cards: ['7-deniers'] });
    await setDoc(doc(db, 'rooms/ROOM1/hands/bob'), { cards: ['1-coupes'] });
    await setDoc(doc(db, 'rooms/OPEN'), { players: ['alice'], status: 'waiting' });
    await setDoc(doc(db, 'rooms/ROOM1/moves/000000'), { index: 0, playerId: 'alice', cardId: 'epees-7', tableIds: [] });
    await setDoc(doc(db, 'rooms/ROOM1/deal/alice'), { commitment: 'abc' });
    await setDoc(doc(db, 'rooms/ROOM1/deal/bob'), { commitment: 'def' });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

describe('Salles : lecture', () => {
  it('un joueur lit sa salle pleine', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'rooms/ROOM1')));
  });

  it('un étranger ne lit pas une salle pleine', async () => {
    await assertFails(getDoc(doc(as('carol'), 'rooms/ROOM1')));
  });

  it('un étranger peut lire une salle à une place pour la rejoindre', async () => {
    await assertSucceeds(getDoc(doc(as('carol'), 'rooms/OPEN')));
  });

  it('un utilisateur connecté peut vérifier qu\'un code est libre', async () => {
    await assertSucceeds(getDoc(doc(as('carol'), 'rooms/FREE1')));
  });

  it('un visiteur non connecté ne lit rien', async () => {
    await assertFails(getDoc(doc(anon(), 'rooms/OPEN')));
  });
});

describe('Salles : création et adhésion (#1905, passent par le serveur)', () => {
  it('le client ne crée pas de salle, même avec soi comme seul joueur', async () => {
    await assertFails(
      setDoc(doc(as('carol'), 'rooms/NEW'), { players: ['carol'], status: 'waiting' }),
    );
  });

  it('le client ne crée pas de salle au nom d\'un autre', async () => {
    await assertFails(
      setDoc(doc(as('carol'), 'rooms/NEW'), { players: ['alice'], status: 'waiting' }),
    );
  });

  it('le client ne rejoint pas une salle à une place libre (sans paiement)', async () => {
    await assertFails(updateDoc(doc(as('bob'), 'rooms/OPEN'), { players: ['alice', 'bob'] }));
  });

  it('rejoindre une salle pleine est refusé', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/ROOM1'), { players: ['alice', 'bob', 'carol'] }));
  });

  it('ajouter un autre joueur que soi est refusé', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/OPEN'), { players: ['alice', 'bob'] }));
  });
});

describe('Salles : écriture de l\'état', () => {
  it('un joueur ne modifie pas l\'état de sa salle (écrit par le serveur, #1993)', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'rooms/ROOM1'), { turn: 'bob' }));
  });

  it('un joueur ne peut pas marquer sa salle comme refusée ni changer son résultat (#1993)', async () => {
    await assertFails(updateDoc(doc(as('bob'), 'rooms/ROOM1'), { declined: true }));
    await assertFails(updateDoc(doc(as('alice'), 'rooms/ROOM1'), { status: 'finished', winner: 'alice' }));
  });

  it('un étranger n\'écrit pas dans une salle', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/ROOM1'), { turn: 'carol' }));
  });

  it('un joueur ne peut pas changer la liste des joueurs', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'rooms/ROOM1'), { players: ['alice', 'carol'] }));
  });

  it('un joueur peut quitter (supprimer) sa salle, un étranger non', async () => {
    await assertFails(deleteDoc(doc(as('carol'), 'rooms/ROOM1')));
    await assertSucceeds(deleteDoc(doc(as('alice'), 'rooms/ROOM1')));
  });
});

describe('Mains privées', () => {
  it('chaque joueur lit sa propre main', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'rooms/ROOM1/hands/alice')));
  });

  it('un joueur ne lit pas la main de l\'adversaire', async () => {
    await assertFails(getDoc(doc(as('alice'), 'rooms/ROOM1/hands/bob')));
  });

  it('un étranger ne lit aucune main', async () => {
    await assertFails(getDoc(doc(as('carol'), 'rooms/ROOM1/hands/alice')));
  });

  it('un joueur écrit sa propre main', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/hands/alice'), { cards: ['2-epees'] }));
  });

  it('un joueur n\'écrit pas la main de l\'adversaire', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/hands/bob'), { cards: [] }));
  });

  it('un étranger n\'écrit pas de main, même dans une salle à une place', async () => {
    await assertFails(setDoc(doc(as('carol'), 'rooms/OPEN/hands/carol'), { cards: [] }));
  });
});

describe('Donne (engagements et graines, #1345)', () => {
  it('un joueur lit les engagements de sa salle', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'rooms/ROOM1/deal/bob')));
  });

  it('un étranger ne lit pas les engagements', async () => {
    await assertFails(getDoc(doc(as('carol'), 'rooms/ROOM1/deal/alice')));
  });

  it('un joueur écrit sa propre graine', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/deal/alice'), { seed: '00ff' }, { merge: true }));
  });

  it('un joueur n\'écrit pas la graine de l\'adversaire', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/deal/bob'), { seed: '00ff' }, { merge: true }));
  });

  it('un étranger n\'écrit rien dans la donne', async () => {
    await assertFails(setDoc(doc(as('carol'), 'rooms/ROOM1/deal/carol'), { commitment: 'x' }, { merge: true }));
  });
});

describe('Coups (#1346)', () => {
  const move = (playerId) => ({ index: 1, playerId, cardId: 'coupes-9', tableIds: [] });

  it('un joueur lit les coups de sa salle', async () => {
    await assertSucceeds(getDoc(doc(as('bob'), 'rooms/ROOM1/moves/000000')));
  });

  it('un étranger ne lit pas les coups', async () => {
    await assertFails(getDoc(doc(as('carol'), 'rooms/ROOM1/moves/000000')));
  });

  it('un joueur envoie son propre coup', async () => {
    await assertSucceeds(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000001'), move('bob')));
  });

  it('un joueur ne peut pas envoyer un coup au nom de l\'autre', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/moves/000001'), move('bob')));
  });

  it('un coup déjà écrit ne peut pas être remplacé', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/moves/000000'), move('alice')));
  });

  it('un étranger n\'envoie aucun coup', async () => {
    await assertFails(setDoc(doc(as('carol'), 'rooms/ROOM1/moves/000001'), move('carol')));
  });

  it('un coup avec un champ inconnu est refusé (#1993)', async () => {
    await assertFails(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000002'), { ...move('bob'), index: 2, admin: true }));
  });

  it('un coup au mauvais type est refusé (#1993)', async () => {
    await assertFails(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000002'), { ...move('bob'), index: '2' }));
    await assertFails(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000002'), { ...move('bob'), index: 2, cardId: 42 }));
    await assertFails(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000002'), { ...move('bob'), index: 2, tableIds: 'x' }));
  });

  it('un coup avec une carte trop longue est refusé (#1993)', async () => {
    await assertFails(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000002'), { ...move('bob'), index: 2, cardId: 'x'.repeat(21) }));
  });

  it('un coup complet du client (avec auto) est accepté (#1993)', async () => {
    await assertSucceeds(setDoc(doc(as('bob'), 'rooms/ROOM1/moves/000002'), { ...move('bob'), index: 2, auto: false }));
  });
});

// Codes d'ami (issue #1736) : lecture par identifiant seulement, création et désactivation par le propriétaire.
describe('Codes d\'ami (#1736)', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'friendCodes/ABC234'), { ownerUid: 'alice', active: true, createdAt: 1 });
    });
  });

  it('un joueur connecté lit un code par son identifiant', async () => {
    await assertSucceeds(getDoc(doc(as('bob'), 'friendCodes/ABC234')));
  });

  it('un visiteur non connecté ne lit pas un code', async () => {
    await assertFails(getDoc(doc(anon(), 'friendCodes/ABC234')));
  });

  it('personne ne peut lister les codes', async () => {
    await assertFails(getDocs(collection(as('bob'), 'friendCodes')));
  });

  it('un joueur crée son propre code actif', async () => {
    await assertSucceeds(setDoc(doc(as('carol'), 'friendCodes/ZZZ999'), { ownerUid: 'carol', active: true, createdAt: 2 }));
  });

  it('on ne crée pas un code au nom d\'un autre joueur', async () => {
    await assertFails(setDoc(doc(as('carol'), 'friendCodes/ZZZ998'), { ownerUid: 'alice', active: true, createdAt: 2 }));
  });

  it('un code créé désactivé est refusé', async () => {
    await assertFails(setDoc(doc(as('carol'), 'friendCodes/ZZZ997'), { ownerUid: 'carol', active: false, createdAt: 2 }));
  });

  it('le propriétaire désactive son code', async () => {
    await assertSucceeds(updateDoc(doc(as('alice'), 'friendCodes/ABC234'), { active: false }));
  });

  it('un autre joueur ne désactive pas le code', async () => {
    await assertFails(updateDoc(doc(as('bob'), 'friendCodes/ABC234'), { active: false }));
  });

  it('le propriétaire ne peut pas réactiver ni réattribuer son code', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'friendCodes/ABC234'), { active: true }));
    await assertFails(updateDoc(doc(as('alice'), 'friendCodes/ABC234'), { ownerUid: 'bob' }));
  });

  it('personne ne supprime un code', async () => {
    await assertFails(deleteDoc(doc(as('alice'), 'friendCodes/ABC234')));
  });

  it('un joueur lit et écrit ses données privées, pas celles d\'un autre', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'users/alice/private/friendCode'), { code: 'ABC234' }));
    await assertSucceeds(getDoc(doc(as('alice'), 'users/alice/private/friendCode')));
    await assertFails(getDoc(doc(as('bob'), 'users/alice/private/friendCode')));
    await assertFails(setDoc(doc(as('bob'), 'users/alice/private/friendCode'), { code: 'X' }));
  });
});

// Demandes d'ami (issue #1737) : création, acceptation, refus, blocage et plafond côté règles.
describe('Demandes d\'ami (#1737)', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'friends/alice/list/dave'), { since: 1 });
      await setDoc(doc(ctx.firestore(), 'blocks/bob/list/carol'), { since: 1 });
    });
  });

  const req = (from, to) => ({ fromUid: from, toUid: to, createdAt: 3 });

  it('un joueur envoie une demande en son nom', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'friendRequests/bob/incoming/alice'), req('alice', 'bob')));
  });

  it('on n\'envoie pas une demande au nom d\'un autre', async () => {
    await assertFails(setDoc(doc(as('alice'), 'friendRequests/bob/incoming/carol'), req('carol', 'bob')));
  });

  it('une demande est refusée si le destinataire a bloqué l\'expéditeur', async () => {
    await assertFails(setDoc(doc(as('carol'), 'friendRequests/bob/incoming/carol'), req('carol', 'bob')));
  });

  it('une demande est refusée si les deux joueurs sont déjà amis', async () => {
    await assertFails(setDoc(doc(as('dave'), 'friendRequests/alice/incoming/dave'), req('dave', 'alice')));
  });

  it('seul le destinataire lit ses demandes', async () => {
    await setDoc(doc(as('alice'), 'friendRequests/bob/incoming/alice'), req('alice', 'bob'));
    await assertSucceeds(getDoc(doc(as('bob'), 'friendRequests/bob/incoming/alice')));
    await assertFails(getDoc(doc(as('carol'), 'friendRequests/bob/incoming/alice')));
  });

  it('l\'expéditeur annule sa demande', async () => {
    await setDoc(doc(as('alice'), 'friendRequests/bob/incoming/alice'), req('alice', 'bob'));
    await assertSucceeds(deleteDoc(doc(as('alice'), 'friendRequests/bob/incoming/alice')));
  });

  it('acceptation : le destinataire crée les deux entrées d\'amis puis supprime la demande', async () => {
    await setDoc(doc(as('alice'), 'friendRequests/bob/incoming/alice'), req('alice', 'bob'));
    await assertSucceeds(setDoc(doc(as('bob'), 'friends/bob/list/alice'), { since: 4 }));
    await assertSucceeds(setDoc(doc(as('bob'), 'friends/alice/list/bob'), { since: 4 }));
    await assertSucceeds(deleteDoc(doc(as('bob'), 'friendRequests/bob/incoming/alice')));
  });

  it('sans demande, on ne peut pas s\'ajouter dans la liste d\'un autre', async () => {
    await assertFails(setDoc(doc(as('bob'), 'friends/alice/list/bob'), { since: 4 }));
  });

  it('une entrée d\'ami ne contient que la date', async () => {
    await setDoc(doc(as('alice'), 'friendRequests/bob/incoming/alice'), req('alice', 'bob'));
    await assertFails(setDoc(doc(as('bob'), 'friends/alice/list/bob'), { since: 4, extra: 'x' }));
  });

  it('la liste d\'amis est lisible par son propriétaire seulement', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'friends/alice/list/dave')));
    await assertFails(getDoc(doc(as('bob'), 'friends/alice/list/dave')));
  });

  it('un joueur retire un ami de sa propre liste, pas de celle d\'un autre', async () => {
    await assertSucceeds(deleteDoc(doc(as('alice'), 'friends/alice/list/dave')));
    await assertFails(deleteDoc(doc(as('bob'), 'friends/alice/list/dave')));
  });

  it('un joueur gère sa liste de blocages', async () => {
    await assertSucceeds(setDoc(doc(as('bob'), 'blocks/bob/list/eve'), { since: 1 }));
    await assertFails(setDoc(doc(as('eve'), 'blocks/bob/list/eve'), { since: 1 }));
  });
});

// Invitations directes (issue #1738) : seulement entre amis, non bloqués, une par jeu.
describe('Invitations directes (#1738)', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'friends/alice/list/bob'), { since: 1 });
      await setDoc(doc(ctx.firestore(), 'friends/bob/list/alice'), { since: 1 });
      await setDoc(doc(ctx.firestore(), 'blocks/bob/list/eve'), { since: 1 });
      await setDoc(doc(ctx.firestore(), 'friends/alice/list/eve'), { since: 1 });
      await setDoc(doc(ctx.firestore(), 'friends/eve/list/alice'), { since: 1 });
    });
  });

  const invite = (from, game = 'rami') => ({
    fromUid: from,
    game,
    roomId: 'ROOM1',
    createdAt: Timestamp.now(),
    expiresAt: Timestamp.fromMillis(Date.now() + 5 * 60 * 1000),
  });

  it('un ami invite un ami à une partie', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice')));
  });

  it('on n\'invite pas quelqu\'un qui n\'est pas ami', async () => {
    await assertFails(setDoc(doc(as('carol'), 'users/bob/invites/carol_rami'), invite('carol')));
  });

  it('on n\'invite pas au nom d\'un autre', async () => {
    await assertFails(setDoc(doc(as('alice'), 'users/bob/invites/carol_rami'), invite('carol')));
  });

  it('un joueur bloqué par le destinataire ne peut pas l\'inviter', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'friends/eve/list/bob'), { since: 1 });
    });
    await assertFails(setDoc(doc(as('eve'), 'users/bob/invites/eve_rami'), invite('eve')));
  });

  it('une seule invitation en attente par jeu : la seconde est refusée', async () => {
    await setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice'));
    await assertFails(setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice')));
  });

  it('une horloge d\'appareil en avance de 90 s ne fait pas refuser l\'invitation (#1963)', async () => {
    const skewed = { ...invite('alice'), expiresAt: Timestamp.fromMillis(Date.now() + 5 * 60 * 1000 + 90 * 1000) };
    await assertSucceeds(setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), skewed));
  });

  it('une invitation expirée encore stockée peut être remplacée par l\'expéditeur (#1963)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/bob/invites/alice_rami'), {
        ...invite('alice'), expiresAt: Timestamp.fromMillis(Date.now() - 60 * 1000),
      });
    });
    await assertSucceeds(setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice')));
  });

  it('une invitation encore valide ne se remplace pas (#1963)', async () => {
    await setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice'));
    await assertFails(setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice')));
  });

  it('une durée supérieure à 5 minutes est refusée', async () => {
    const long = { ...invite('alice'), expiresAt: Timestamp.fromMillis(Date.now() + 60 * 60 * 1000) };
    await assertFails(setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), long));
  });

  it('seul le destinataire lit ses invitations', async () => {
    await setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice'));
    await assertSucceeds(getDoc(doc(as('bob'), 'users/bob/invites/alice_rami')));
    await assertFails(getDoc(doc(as('alice'), 'users/bob/invites/alice_rami')));
  });

  it('le destinataire refuse, l\'expéditeur annule', async () => {
    await setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice'));
    await assertSucceeds(deleteDoc(doc(as('bob'), 'users/bob/invites/alice_rami')));
    await setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice'));
    await assertSucceeds(deleteDoc(doc(as('alice'), 'users/bob/invites/alice_rami')));
  });

  it('une invitation ne se modifie pas', async () => {
    await setDoc(doc(as('alice'), 'users/bob/invites/alice_rami'), invite('alice'));
    await assertFails(updateDoc(doc(as('bob'), 'users/bob/invites/alice_rami'), { game: 'chkobba' }));
  });
});

describe('pseudo public (issue #1802)', () => {
  const as = (uid) => env.authenticatedContext(uid).firestore();

  it('un joueur lit le pseudo d\'un autre par id', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'publicProfiles/bob'), { name: 'Sfaxi_Lion' });
    });
    await assertSucceeds(getDoc(doc(as('alice'), 'publicProfiles/bob')));
  });

  it('pas de listing des pseudos', async () => {
    await assertFails(getDocs(collection(as('alice'), 'publicProfiles')));
  });

  it('seul le propriétaire écrit son pseudo', async () => {
    await assertSucceeds(setDoc(doc(as('bob'), 'publicProfiles/bob'), { name: 'Brave_Tigre' }));
    await assertFails(setDoc(doc(as('bob'), 'publicProfiles/alice'), { name: 'Faux' }));
  });

  it('refuse un pseudo trop court, trop long ou avec d\'autres champs', async () => {
    await assertFails(setDoc(doc(as('bob'), 'publicProfiles/bob'), { name: 'ab' }));
    await assertFails(setDoc(doc(as('bob'), 'publicProfiles/bob'), { name: 'x'.repeat(15) }));
    await assertFails(setDoc(doc(as('bob'), 'publicProfiles/bob'), { name: 'Brave', extra: 1 }));
  });
});


describe('Tag du pseudo', () => {
  const reserve = (uid, key) => setDoc(doc(as(uid), `pseudoTags/${key}`), { ownerUid: uid });
  const publish = (uid, data) => setDoc(doc(as(uid), `publicProfiles/${uid}`), data);

  it('une paire pseudo + tag ne se réserve qu\'une fois', async () => {
    await assertSucceeds(reserve('bob', 'sami#4827'));
    await assertFails(reserve('alice', 'sami#4827'));
    await assertFails(reserve('alice', 'sami#48'));
  });

  it('le tag publié doit être réservé par le joueur, accents compris', async () => {
    await reserve('bob', 'Émile#0042');
    await assertSucceeds(publish('bob', { name: 'Émile', tag: '0042' }));
    await assertFails(publish('alice', { name: 'Émile', tag: '0042' }));
  });

  it('le tag attribué ne change plus', async () => {
    await reserve('bob', 'sami#1111');
    await reserve('bob', 'sami#2222');
    await assertSucceeds(publish('bob', { name: 'Sami', tag: '1111' }));
    await assertFails(publish('bob', { name: 'Sami', tag: '2222' }));
    await assertFails(publish('bob', { name: 'Sami' }));
  });
});

describe('compteurs de débit (issue #1740)', () => {
  it('le client ne lit ni n\'écrit les compteurs', async () => {
    await assertFails(getDoc(doc(as('alice'), 'rateLimits/alice_invite')));
    await assertFails(setDoc(doc(as('alice'), 'rateLimits/alice_invite'), { count: 0, windowStart: 0 }));
  });
});

describe('Accords de fin de manche (issue #1844)', () => {
  it('un joueur écrit son accord pour la manche en cours', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/acks/1_alice'), { round: 1, playerId: 'alice' }));
  });

  it('on n\'écrit pas l\'accord d\'un autre joueur', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/acks/1_bob'), { round: 1, playerId: 'bob' }));
  });

  it('l\'identifiant doit correspondre à la manche et au joueur', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/acks/2_alice'), { round: 1, playerId: 'alice' }));
  });

  it('un étranger n\'écrit pas d\'accord', async () => {
    await assertFails(setDoc(doc(as('carol'), 'rooms/ROOM1/acks/1_carol'), { round: 1, playerId: 'carol' }));
  });

  it('un accord ne se modifie pas et ne s\'efface pas', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/acks/1_alice'), { round: 1, playerId: 'alice' }));
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/acks/1_alice'), { round: 1, playerId: 'alice' }));
    await assertFails(deleteDoc(doc(as('alice'), 'rooms/ROOM1/acks/1_alice')));
  });

  it('les joueurs de la salle lisent les accords, pas un étranger', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/acks/1_alice'), { round: 1, playerId: 'alice' }));
    await assertSucceeds(getDocs(collection(as('bob'), 'rooms/ROOM1/acks')));
    await assertFails(getDocs(collection(as('carol'), 'rooms/ROOM1/acks')));
  });
});

describe('Solde de pièces (issue #1890)', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'wallets/alice'), { balance: 50, adsToday: 0, lastAdDate: '2026-01-01' });
    });
  });

  it('le joueur lit son propre solde', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'wallets/alice')));
  });

  it('un autre joueur ne lit pas le solde', async () => {
    await assertFails(getDoc(doc(as('bob'), 'wallets/alice')));
  });

  it('le joueur ne peut pas écrire son solde', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'wallets/alice'), { balance: 999999 }));
  });

  it('le joueur ne peut pas créer de solde', async () => {
    await assertFails(setDoc(doc(as('bob'), 'wallets/bob'), { balance: 1000 }));
  });

  it('pas de listing des soldes', async () => {
    await assertFails(getDocs(collection(as('alice'), 'wallets')));
  });

  it('un visiteur non connecté ne lit rien', async () => {
    await assertFails(getDoc(doc(anon(), 'wallets/alice')));
  });

  it('le joueur lit son historique (issue #1934)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'wallets/alice/ledger/e1'), { type: 'ad', amount: 30, balance: 80, createdAt: 1 });
    });
    await assertSucceeds(getDocs(collection(as('alice'), 'wallets/alice/ledger')));
  });

  it('un autre joueur ne lit pas l historique d alice (issue #1934)', async () => {
    await assertFails(getDocs(collection(as('bob'), 'wallets/alice/ledger')));
  });

  it('le joueur ne peut pas écrire dans son historique (issue #1934)', async () => {
    await assertFails(setDoc(doc(as('alice'), 'wallets/alice/ledger/e2'), { type: 'ad', amount: 9999, balance: 9999, createdAt: 2 }));
  });
});

describe('Retrait de réservation (issue #1918)', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'wallets/alice'), {
        balance: 30, adsToday: 0, lastAdDate: '2026-01-01',
        hold: { amount: 10, roomId: 'ROOM9', until: Timestamp.fromMillis(Date.now() + 60000) },
      });
    });
  });

  it('le propriétaire retire son hold (champ supprimé) : accepté', async () => {
    await assertSucceeds(updateDoc(doc(as('alice'), 'wallets/alice'), { hold: deleteField() }));
  });

  it('le propriétaire retire son hold (null) : accepté', async () => {
    await assertSucceeds(updateDoc(doc(as('alice'), 'wallets/alice'), { hold: null }));
  });

  it('modifier le solde en même temps : refusé', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'wallets/alice'), { hold: null, balance: 999 }));
  });

  it('modifier le compteur de pubs : refusé', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'wallets/alice'), { hold: null, adsToday: 0, lastAdDate: '2026-02-02' }));
  });

  it('poser un hold : refusé', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'wallets/alice'), {
      hold: { amount: 10, roomId: 'ROOM1', until: Timestamp.fromMillis(Date.now() + 60000) },
    }));
  });

  it('ajouter un autre champ en retirant le hold : refusé', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'wallets/alice'), { hold: null, extra: 'x' }));
  });

  it('un autre joueur ne peut pas retirer le hold : refusé', async () => {
    await assertFails(updateDoc(doc(as('bob'), 'wallets/alice'), { hold: null }));
  });
});

describe('Récompenses pub (issue #1891)', () => {
  it('le client ne lit ni n\'écrit les récompenses déjà créditées', async () => {
    await assertFails(getDoc(doc(as('alice'), 'adRewards/tx-1')));
    await assertFails(setDoc(doc(as('alice'), 'adRewards/tx-2'), { uid: 'alice' }));
  });
});


describe('Jetons d\'appareil (#1985)', () => {
  const device = (locale = 'fr') => ({ locale, updatedAt: Timestamp.now() });

  it('un joueur écrit ses propres jetons', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'users/alice/devices/tok1'), device()));
  });

  it('un autre joueur ne peut pas écrire les jetons d\'alice', async () => {
    await assertFails(setDoc(doc(as('bob'), 'users/alice/devices/tok1'), device()));
  });

  it('un joueur ne lit pas les jetons, même les siens', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/alice/devices/tok1'), device());
    });
    await assertFails(getDoc(doc(as('alice'), 'users/alice/devices/tok1')));
  });

  it('langue hors fr/ar refusée', async () => {
    await assertFails(setDoc(doc(as('alice'), 'users/alice/devices/tok1'), device('de')));
  });

  it('champs supplémentaires refusés', async () => {
    await assertFails(setDoc(doc(as('alice'), 'users/alice/devices/tok1'), { ...device(), ip: '1.2.3.4' }));
  });

  it('un joueur supprime ses propres jetons, pas ceux d\'un autre', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/alice/devices/tok1'), device());
    });
    await assertFails(deleteDoc(doc(as('bob'), 'users/alice/devices/tok1')));
    await assertSucceeds(deleteDoc(doc(as('alice'), 'users/alice/devices/tok1')));
  });
});

describe('Notice « pas assez de pièces » (#1919)', () => {
  const notice = () => ({ notice: { type: 'noCoins', at: serverTimestamp() } });

  it('un étranger pose la notice sur une salle à une place en attente', async () => {
    await assertSucceeds(updateDoc(doc(as('carol'), 'rooms/OPEN'), notice()));
  });

  it('la notice ne se pose qu’une fois', async () => {
    await assertSucceeds(updateDoc(doc(as('carol'), 'rooms/OPEN'), notice()));
    await assertFails(updateDoc(doc(as('bob'), 'rooms/OPEN'), notice()));
  });

  it('un joueur déjà dans la salle ne pose pas la notice', async () => {
    await assertFails(updateDoc(doc(as('alice'), 'rooms/OPEN'), notice()));
  });

  it('pas de notice sur une salle pleine', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/ROOM1'), notice()));
  });

  it('la notice refusée si un autre champ change en même temps', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/OPEN'), {
      ...notice(),
      players: ['alice', 'carol'],
    }));
  });

  it('le type doit être noCoins', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/OPEN'), {
      notice: { type: 'autre', at: serverTimestamp() },
    }));
  });

  it('l’horodatage doit être celui du serveur', async () => {
    await assertFails(updateDoc(doc(as('carol'), 'rooms/OPEN'), {
      notice: { type: 'noCoins', at: Timestamp.fromDate(new Date(0)) },
    }));
  });
});

describe('Coups de Domino en ligne (#2079)', () => {
  const play = (playerId) => ({ index: 0, playerId, kind: 'play', tileId: '3-4', side: 'left' });

  it('un joueur lit les coups de Domino de sa salle', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'rooms/ROOM1/domino_moves/000000'), play('alice'));
    });
    await assertSucceeds(getDoc(doc(as('bob'), 'rooms/ROOM1/domino_moves/000000')));
  });

  it('un étranger ne lit pas les coups de Domino', async () => {
    await assertFails(getDoc(doc(as('carol'), 'rooms/ROOM1/domino_moves/000000')));
  });

  it('un joueur envoie son propre coup de Domino', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/domino_moves/000000'), play('alice')));
  });

  it('un joueur ne joue pas au nom de l\'autre', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/domino_moves/000000'), play('bob')));
  });

  it('un coup refusé si la nature du coup est inconnue', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/domino_moves/000000'), { ...play('alice'), kind: 'triche' }));
  });

  it('un champ inconnu fait échouer l\'écriture', async () => {
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/domino_moves/000000'), { ...play('alice'), score: 99 }));
  });

  it('un coup de Domino déjà écrit ne peut pas être remplacé', async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'rooms/ROOM1/domino_moves/000000'), play('alice')));
    await assertFails(setDoc(doc(as('alice'), 'rooms/ROOM1/domino_moves/000000'), { ...play('alice'), kind: 'pass' }));
  });

  it('un étranger n\'écrit aucun coup de Domino', async () => {
    await assertFails(setDoc(doc(as('carol'), 'rooms/ROOM1/domino_moves/000000'), play('carol')));
  });
});

describe('Salles à plus de 2 joueurs (#2359)', () => {
  const notice = () => ({ notice: { type: 'noCoins', at: serverTimestamp() } });
  const seed = (players) => env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'rooms/FOUR'), { players, status: 'waiting', capacity: 4, humans: 3 });
  });

  it('un invité lit la salle tant qu\'une place humaine reste libre', async () => {
    await seed(['alice', 'bob']);
    await assertSucceeds(getDoc(doc(as('carol'), 'rooms/FOUR')));
    await assertSucceeds(updateDoc(doc(as('carol'), 'rooms/FOUR'), notice()));
  });

  it('une salle complète est fermée aux étrangers', async () => {
    await seed(['alice', 'bob', 'dan']);
    await assertFails(getDoc(doc(as('carol'), 'rooms/FOUR')));
    await assertFails(updateDoc(doc(as('carol'), 'rooms/FOUR'), notice()));
  });
});
