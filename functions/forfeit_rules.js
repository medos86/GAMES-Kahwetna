// Règles de forfait Chkobba (issue #2034), sans Firebase pour être testables seules.
//
// Valeurs de présence écrites dans presence/{salle}/{uid} :
//  - 'online'  : joueur connecté ;
//  - 'offline' : coupure réseau (onDisconnect) : on laisse la fenêtre de reconnexion ;
//  - 'left'    : sortie volontaire : pas de fenêtre, le forfait part tout de suite.

// Fenêtre de reconnexion, alignée sur ReconnectPolicy (10 s) côté client, avec une marge.
const RECONNECT_WINDOW_MS = 15000;

/** Vrai si la valeur signifie que le joueur n'est plus dans la partie. */
const isGone = (value) => value === 'offline' || value === 'left';

/** Délai avant de statuer : 0 pour une sortie volontaire, la fenêtre sinon. */
const reconnectWaitMs = (value) => (value === 'left' ? 0 : RECONNECT_WINDOW_MS);

module.exports = { RECONNECT_WINDOW_MS, isGone, reconnectWaitMs };
