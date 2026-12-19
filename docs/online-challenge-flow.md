# Flux de défi en ligne (Chkobba)

Référence pour l'issue #1984. Le code de référence est
`lib/core/multiplayer/challenge_state.dart` (transitions) et
`lib/core/multiplayer/invite_service.dart` (effets : écritures, réservations).

## États (côté expéditeur)

| État       | Signification                                              |
|------------|------------------------------------------------------------|
| idle       | Aucun défi en cours                                        |
| sending    | Salle créée, réservation de 10 pièces faite, invitation en écriture |
| waiting    | Invitation confirmée, en attente de l'ami (compte à rebours 60 s) |
| accepted   | L'ami a rejoint : la partie démarre                        |
| declined   | L'ami a refusé (`declined: true` sur la salle)             |
| cancelled  | L'expéditeur a annulé                                      |
| expired    | Aucune réponse dans le délai (60 s)                        |
| failed     | Envoi refusé (hors ligne, pas ami, en attente...) ou non confirmé |

## Transitions

| De       | Événement        | Vers      |
|----------|------------------|-----------|
| idle     | startSend        | sending   |
| sending  | sendConfirmed    | waiting   |
| sending  | sendRefused      | failed    |
| sending  | sendUnconfirmed  | failed    |
| waiting  | friendAccepted   | accepted  |
| waiting  | friendDeclined   | declined  |
| waiting  | userCancelled    | cancelled |
| waiting  | timedOut         | expired   |
| terminal | reset            | idle      |

Toute autre paire lève `IllegalChallengeTransition`. Le test
`test/core/multiplayer/challenge_state_test.dart` couvre les 8 × 9 paires.

## Qui écrit, qui libère

- **Création de salle et réservation** : `createRoomPaid` (serveur). Le
  client ne touche jamais au solde.
- **Invitation** : `users/{ami}/invites/{expéditeur}_{jeu}`, écrite par le
  client, bornée par `ConnectionLostException` (10 s).
- **Refus** : `declineRoomPaid` (serveur, réservé au destinataire). Il pose
  `declined: true` et libère la réservation de l'expéditeur.
- **Annulation** : `cancelRoomPaid` (serveur). Si la partie a déjà démarré,
  il répond `started` et ne rembourse rien.
- **Expiration** : la salle en attente est supprimée par
  `cleanupStaleRooms` (toutes les 5 min), qui libère aussi les réservations
  restées sur des salles supprimées (`releaseHoldsForRooms`).
- **Fermeture de l'écran d'attente** : `releaseWaitingRoom` annule la
  salle sans bloquer l'interface.

Règle : tout état terminal lève la réservation (`challengeReleasesHold`).

## Audit (points traités)

1. Ami hors ligne : vérifié avant toute écriture (#1973).
2. Refus visible côté expéditeur via `declined` (#1975).
3. Annulation côté serveur, jamais `deleteRoom` depuis le client (#1976).
4. Réservations libérées sur refus, annulation, expiration, échec d'envoi,
   fermeture d'écran et nettoyage serveur (#1978, #1979).
5. Durée unique de 60 s, client et serveur, avec test de parité (#1980).
6. Double appel (double tap) bloqué par un verrou par défi (#1981).
7. Délais réseau bornés à 10 s, erreurs remontées au lieu d'être avalées (#1982).

## Reste à faire

- Brancher la machine d'états dans `live_friends_screen.dart` (aujourd'hui
  le flux suit encore les états implicites de `InviteService`).
- Afficher la perte de connexion pendant l'attente via `.info/connected` (#1982).
- Notifications d'invitation hors application (#1985).
