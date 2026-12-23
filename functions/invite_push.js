// Notifications push d'une invitation (issue #1985, partie envoi).
// - Invitation créée : notification visible, texte générique (ni pseudo ni données de jeu).
// - Invitation supprimée (acceptée, refusée, expirée, annulée) : message silencieux qui retire la notification.
// Les jetons sont lus dans users/{uid}/devices/{jeton} ; un jeton invalide est supprimé.

// Texte par défaut (Chkobba) : même forme qu'avant, gardée pour les appelants existants.
const INVITE_PUSH_TEXT = {
  fr: { title: 'Chkobba', body: "Un ami t'invite à jouer" },
  ar: { title: 'شكوبة', body: 'صديق يدعوك للعب' },
};
const DEFAULT_LOCALE = 'fr';

// Nom du jeu affiché dans le titre, par identifiant de jeu (#2133).
const GAME_NAMES = {
  chkobba: { fr: 'Chkobba', ar: 'شكوبة' },
  domino: { fr: 'Domino', ar: 'الدومينو' },
};

// Codes FCM qui signifient « ce jeton ne reçoit plus rien » : on le supprime.
const INVALID_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

/** Titre selon le jeu, corps commun. Jeu inconnu : titre par défaut (Chkobba). */
function textFor(locale, game = 'chkobba') {
  const loc = INVITE_PUSH_TEXT[locale] ? locale : DEFAULT_LOCALE;
  const names = GAME_NAMES[game] ?? GAME_NAMES.chkobba;
  return { title: names[loc], body: INVITE_PUSH_TEXT[loc].body };
}

/** Jetons utilisables : chaînes non vides, sans doublon. */
function usableTokens(tokens) {
  const seen = new Set();
  for (const t of tokens) {
    if (typeof t === 'string' && t.trim() !== '') seen.add(t.trim());
  }
  return [...seen];
}

/** Charge utile visible : une invitation vient d'arriver. */
function buildInvitePush({ tokens, inviteId, locale, game }) {
  const text = textFor(locale, game);
  return {
    tokens: usableTokens(tokens),
    notification: { title: text.title, body: text.body },
    data: { type: 'invite', inviteId },
    // Priorité haute : sans elle, Android peut retarder l'invitation en veille, et iPhone la classer en basse priorité.
    android: { priority: 'high', collapseKey: inviteId },
    apns: { headers: { 'apns-priority': '10' } },
  };
}

/** Charge utile silencieuse : l'invitation n'existe plus, la notification doit disparaître. */
function buildInviteClosePush({ tokens, inviteId }) {
  return {
    tokens: usableTokens(tokens),
    data: { type: 'invite_closed', inviteId },
    android: { priority: 'high', collapseKey: inviteId },
    apns: {
      headers: { 'apns-priority': '5' },
      payload: { aps: { 'content-available': 1 } },
    },
  };
}

/** Jetons à supprimer d'après la réponse FCM (même ordre que les jetons envoyés). */
function invalidTokensFrom(tokens, responses) {
  const invalid = [];
  responses.forEach((r, i) => {
    if (!r.success && INVALID_TOKEN_CODES.has(r.error?.code)) invalid.push(tokens[i]);
  });
  return invalid;
}

/** Envoie [build] à chaque appareil de [uid], un envoi par langue. Retourne { sent, pruned }. */
async function pushToDevices({ db, messaging, uid, build }) {
  const snap = await db.collection(`users/${uid}/devices`).get();
  const byLocale = new Map();
  for (const doc of snap.docs) {
    const locale = doc.data()?.locale ?? DEFAULT_LOCALE;
    if (!byLocale.has(locale)) byLocale.set(locale, []);
    byLocale.get(locale).push(doc.id);
  }

  let sent = 0;
  let pruned = 0;
  for (const [locale, rawTokens] of byLocale) {
    const message = build({ tokens: rawTokens, locale });
    if (message.tokens.length === 0) continue;
    const res = await messaging.sendEachForMulticast(message);
    sent += res.successCount;
    for (const token of invalidTokensFrom(message.tokens, res.responses)) {
      await db.doc(`users/${uid}/devices/${token}`).delete();
      pruned += 1;
    }
  }
  return { sent, pruned };
}

/** Notifie le destinataire [uid] qu'une invitation [inviteId] vient d'être créée. */
function notifyInvitee({ db, messaging, uid, inviteId, game }) {
  return pushToDevices({
    db,
    messaging,
    uid,
    build: ({ tokens, locale }) => buildInvitePush({ tokens, inviteId, locale, game }),
  });
}

/** Retire la notification de [inviteId] chez le destinataire [uid]. */
function notifyInviteClosed({ db, messaging, uid, inviteId }) {
  return pushToDevices({
    db,
    messaging,
    uid,
    build: ({ tokens }) => buildInviteClosePush({ tokens, inviteId }),
  });
}

module.exports = {
  INVITE_PUSH_TEXT,
  buildInvitePush,
  buildInviteClosePush,
  invalidTokensFrom,
  notifyInvitee,
  notifyInviteClosed,
  usableTokens,
};
