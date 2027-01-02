// Faux Firestore partagé par les tests de salles.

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
  // Lecture hors transaction d'un document.
  const readable = (base) => (id) => {
    const ref = docWithWhere(base)(id);
    return { ...ref, get: async () => ({ exists: data.has(ref.path), data: () => data.get(ref.path) }) };
  };
  return {
    data,
    collection: (name) => ({ doc: readable(name), where: whereOn(name) }),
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

module.exports = { fakeDb, withCoins, NOW };
