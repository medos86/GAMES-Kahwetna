// Décision des notifications d'un défi (issue #1985). Fonction pure, sans envoi :
// elle dit à qui notifier et quel message, selon l'événement sur l'invitation.
// L'envoi FCM (#1739) branchera ce résultat ; pas de notification pour une annulation.

/** Événements d'invitation qui déclenchent une notification. */
const EVENTS = {
  created: 'created',
  declined: 'declined',
  expired: 'expired',
  accepted: 'accepted',
  cancelled: 'cancelled',
};

/**
 * Retourne la liste des notifications à envoyer : [{ to: 'sender'|'recipient', kind }].
 * Vide si l'événement ne concerne personne (annulation par l'expéditeur).
 */
function notificationsFor(event) {
  switch (event) {
    case EVENTS.created:
      return [{ to: 'recipient', kind: 'challenged' }];
    case EVENTS.declined:
      return [{ to: 'sender', kind: 'declined' }];
    case EVENTS.expired:
      return [{ to: 'sender', kind: 'expired' }];
    case EVENTS.accepted:
      return [{ to: 'sender', kind: 'accepted' }];
    case EVENTS.cancelled:
      return [];
    default:
      throw new Error(`Événement de défi inconnu : ${event}`);
  }
}

/**
 * Clé d'idempotence : une même notification ne part qu'une fois pour un défi donné.
 * Retourne par exemple 'inv_1_declined_sender'.
 */
function notificationKey(inviteId, notification) {
  return `${inviteId}_${notification.kind}_${notification.to}`;
}

module.exports = { EVENTS, notificationsFor, notificationKey };
