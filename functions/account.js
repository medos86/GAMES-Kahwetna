// Suppression des données d'un compte (issue #1743).
//
// Logique pure : la base est injectée (Firestore Admin en production, un faux
// dans les tests), pour que le test puisse vérifier exactement ce qui est effacé.
// Les règles Firestore interdisent au client d'effacer les listes des autres
// joueurs et les codes d'ami, d'où cette fonction côté serveur.

const BATCH_LIMIT = 400;
const ROOM_SUBCOLLECTIONS = ['moves', 'domino_moves', 'deal', 'reveal', 'hands', 'acks'];

/// Collecte toutes les références à effacer pour [uid], sans rien supprimer.
async function collectAccountRefs(db, uid) {
  const refs = new Map();
  const keep = (ref) => refs.set(ref.path, ref);
  const keepAll = (snap) => snap.docs.forEach((doc) => keep(doc.ref));

  // Profil, données privées et invitations reçues.
  const user = db.collection('users').doc(uid);
  keep(user);
  keepAll(await user.collection('private').get());
  keepAll(await user.collection('invites').get());
  // Jetons FCM des appareils : sans eux, les notifications partiraient encore vers l'appareil.
  keepAll(await user.collection('devices').get());

  // Pseudo public (publicProfiles) : visible des autres joueurs, effacé avec le compte (issue #2187).
  keep(db.collection('publicProfiles').doc(uid));

  // Liste d'amis : ses entrées, et l'entrée miroir chez chaque ami.
  const friends = await db.collection('friends').doc(uid).collection('list').get();
  keepAll(friends);
  for (const doc of friends.docs) {
    keep(db.collection('friends').doc(doc.id).collection('list').doc(uid));
  }

  // Portefeuille (solde, réservation) et son historique : effacés avec le compte (issue #1939).
  const wallet = db.collection('wallets').doc(uid);
  keep(wallet);
  keepAll(await wallet.collection('ledger').get());

  // Blocages déclarés par le joueur.
  keepAll(await db.collection('blocks').doc(uid).collection('list').get());

  // Demandes reçues, et demandes envoyées par le joueur.
  keepAll(await db.collection('friendRequests').doc(uid).collection('incoming').get());
  keepAll(await db.collectionGroup('incoming').where('fromUid', '==', uid).get());

  // Invitations envoyées par le joueur à ses amis.
  keepAll(await db.collectionGroup('invites').where('fromUid', '==', uid).get());

  // Codes d'ami du joueur.
  keepAll(await db.collection('friendCodes').where('ownerUid', '==', uid).get());

  // Réservations pseudo + tag du joueur.
  keepAll(await db.collection('pseudoTags').where('ownerUid', '==', uid).get());

  // Salles où le joueur est présent, avec leurs sous-collections de jeu.
  const rooms = await db.collection('rooms').where('players', 'array-contains', uid).get();
  for (const room of rooms.docs) {
    keep(room.ref);
    for (const sub of ROOM_SUBCOLLECTIONS) {
      keepAll(await room.ref.collection(sub).get());
    }
  }

  return [...refs.values()];
}

/// Efface toutes les données liées à [uid]. Renvoie le nombre de documents effacés.
async function deleteAccountData(db, uid) {
  const refs = await collectAccountRefs(db, uid);
  for (let i = 0; i < refs.length; i += BATCH_LIMIT) {
    const batch = db.batch();
    refs.slice(i, i + BATCH_LIMIT).forEach((ref) => batch.delete(ref));
    await batch.commit();
  }
  return refs.length;
}

module.exports = { collectAccountRefs, deleteAccountData };
