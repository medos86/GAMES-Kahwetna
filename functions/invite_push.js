// Notification push d'une invitation (issue #1985, partie envoi).
// Texte générique : ni pseudo ni données de jeu, pour rester lisible sur l'écran verrouillé.
// Les jetons sont lus dans users/{uid}/devices/{jeton} ; un jeton invalide est supprimé.

const INVITE_PUSH_TEXT = {
  fr: { title: 'Chkobba', body: "Un ami t'invite à jouer" },
  ar: { title: 'شكوبة', body: 'صديق يدعوك للعب' },
};
const DEFAULT_LOCALE = 'fr';

// Codes FCM qui signifient « ce jeton ne reçoit plus rien » : on le supprime.
const INVALID_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

function textFor(locale) {
  return INVITE_PUSH_TEXT[locale] ?? INVITE_PUSH_TEXT[DEFAULT_LOCALE];
}

/** Jetons utilisables : chaînes non vides, sans doublon. */
function usableTokens(tokens) {
  const seen = new Set();
  for (const t of tokens) {
    if (typeof t === 'string' && t.trim() !== '') seen.add(t.trim());
  }
  return [...seen];
}

/** Charge utile d'une invitation pour un groupe de jetons de même langue. */
function buildInvitePush({ tokens, inviteId, locale }) {
  const text = textFor(locale);
  return {
    tokens: usableTokens(tokens),
    notification: { title: text.title, body: text.body },
    data: { type: 'invite', inviteId },
    android: { collapseKey: inviteId },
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

/**
 * Envoie la notification au destinataire [uid] de l'invitation [inviteId].
 * Retourne { sent, pruned }. Sans jeton, ne touche pas à FCM.
 */
async function notifyInvitee({ db, messaging, uid, inviteId }) {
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
    const message = buildInvitePush({ tokens: rawTokens, inviteId, locale });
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

module.exports = { INVITE_PUSH_TEXT, buildInvitePush, invalidTokensFrom, notifyInvitee, usableTokens };
