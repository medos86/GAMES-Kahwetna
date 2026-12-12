# Audit du mode en ligne (Chkobba, 2 joueurs)

Commit audité : 13a12aad41af2c799a8677c2069749e38b3cfcb0 (clone public, lecture seule).
Méthode : lecture du code (lib/core/multiplayer, lib/features/chkobba/online, firestore/firestore.rules).
Limite : Flutter n'est pas installé dans cet environnement, les tests n'ont pas été exécutés.

## Architecture

- Pas de serveur de jeu : Firestore sert de salle partagée (rooms/{code}).
- Coups : rooms/{code}/moves/{index}, un document par coup, index = identifiant (ordre garanti).
- Donne : engagement SHA-256 puis révélation de graine (donne équitable, #1345).
- Révélation de la carte choisie : rooms/{code}/reveal/current.
- Chaque appareil rejoue la logique localement (moteur de règles commun).

## Points solides

1. Ordre des coups : `receive` trie par index, attend un trou, ignore les doublons. Bon.
2. Pas de réécriture de coup : règles `allow update, delete: if false` sur moves. Bon.
3. Auteur imposé : `playerId == request.auth.uid` à la création d'un coup. Bon.
4. Donne équitable : engagement avant révélation, refus d'une graine sans engagement ou fausse. Bon.
5. Coupure réseau : machine de reconnexion avec délai borné (10 s) et message d'échec. Bon.
6. Temps écoulé : un seul appareil (celui du joueur en retard) écrit le coup automatique. Bon.
7. Coup illégal reçu : signalé, non appliqué. Bon.
8. Tests : nombreux tests unitaires (move_sync, deal, reconnect, reveal, rules via émulateur en CI).

## Problèmes et risques

### Critique
- **C1. Les règles Firestore ne vérifient pas le coup.** Elles contrôlent l'auteur et l'unicité, mais pas le tour, la présence de la carte dans la main, ni la légalité de la prise. Un client modifié peut écrire n'importe quel coup valide en apparence ; les autres appareils le rejettent seulement à la réception (`onIllegal`), ce qui peut bloquer la partie : `receive` s'arrête sur ce coup, et l'index suivant n'arrive jamais. Risque d'attente infinie pour l'adversaire honnête.
- **C2. Les mains sont lisibles et dérivables côté client.** Le modèle repose sur la confiance : la donne est dérivée des graines révélées, donc chaque client connaît tout le paquet après révélation. Acceptable pour un jeu entre amis, mais la triche est facile (un client peut voir la carte de l'adversaire avant de jouer si la graine est connue).

### Élevé
- **E1. Coup illégal bloquant.** Quand `onIllegal` est fourni, `receive` fait un `return` : tous les coups suivants restent ignorés sans message clair ni récupération. Voir C1.
- **E2. Pas de vérification du statut de salle.** Un coup peut être écrit alors que la partie est terminée (`winner != null`) ; la règle ne le bloque pas, seul le client le fait.
- **E3. Le timer de tour est local.** Chaque appareil lance son propre `Timer` de 15 s. Une horloge désynchronisée ou un appareil en veille peut déclencher `playAuto` au mauvais moment. `_onTurnExpired` ne s'exécute que si `isMyTurn`, ce qui limite le risque, mais il n'y a pas de temps serveur.
- **E4. Coupure : la reprise ne rejoue pas les coups manqués explicitement.** `OnlineLink` dit que les coups manqués sont rattrapés par `receive`, mais la reprise dépend du listener Firestore qui reprend seul. Si le listener est coupé sans être relancé, rien ne le relance (aucune relance de `listen()` visible).

### Moyen
- **M1. Un coup est appliqué localement avant l'envoi.** `_commit` change `state` puis fait `await store.append`. En cas d'échec, l'état est restauré, mais l'UI a pu afficher le coup entre-temps. Un retour arrière visuel est possible, à tester.
- **M2. Index local `applied` à risque de course.** Deux coups envoyés très vite à partir du même `applied` : le second `set` sur le même index échoue côté règles (déjà écrit), le joueur reçoit « Coup non envoyé, réessaie » alors que l'état a déjà avancé. Le retour arrière restaure `applied`, ce qui est cohérent, mais le message est trompeur.
- **M3. Suppression de salle sans nettoyage des sous-collections.** `deleteRoom` supprime le document ; les `moves`, `hands`, `deal`, `reveal` restent (les règles ne suppriment pas les sous-collections). Données orphelines et coût.
- **M4. Pas de limite de taille ni de validation de format dans les règles** pour `moves`, `reveal` et `deal` (seul l'auteur est vérifié). Un client peut écrire des champs arbitraires.

### Faible
- **F1.** `allow list: if false` sur rooms : bien, mais `get` est ouvert à tout utilisateur connecté quand la salle n'est pas pleine : un code découvert permet de voir les pseudos (`names`).
- **F2.** Pas de `Timestamp` serveur dans les coups : impossible de trier par heure réelle, seul l'index compte.

## Fluidité

- Les coups passent par Firestore en temps réel : latence typique de quelques centaines de ms, dépend du réseau.
- Pas de file d'attente locale hors ligne pour les coups : un coup joué pendant une coupure est refusé ou perdu (le joueur doit réessayer).
- Le rattrapage des coups manqués se fait à la reconnexion via le listener ; pas de test de reprise longue visible dans ce qui a été lu.

## Recommandations (par priorité)

1. **Valider les coups côté serveur** (Cloud Functions : tour, carte en main, prise légale) ou au minimum faire écrire le résultat et vérifier en transaction. C'est le correctif principal pour C1 et C2.
2. **Ne pas bloquer sur un coup illégal reçu** : le signaler, ignorer l'index, ou demander une resynchronisation, au lieu de geler la partie (E1).
3. **Bloquer les coups après fin de partie** dans les règles, ou vérifier le statut côté écriture (E2).
4. **Nettoyer les sous-collections** à la suppression de salle (M3), ou planifier une purge.
5. **Valider le schéma** des documents `moves`, `reveal`, `deal` dans les règles (taille, types, clés autorisées) (M4).
6. **Tests à ajouter** : coup reçu illégal (ne doit pas bloquer la suite), double envoi sur le même index, reprise après coupure avec coups manqués, fin de partie puis coup refusé.
7. **Mesurer la fluidité réelle** sur deux appareils (latence, coupure Wi-Fi/4G) : le code ne le prouve pas.

## Conclusion

La conception est saine sur l'ordre, l'unicité et l'équité de la donne, et la couverture de tests est large. Le point faible principal est la confiance accordée aux clients : les règles ne valident pas le contenu des coups, et un coup invalide peut figer la partie pour l'adversaire. À corriger avant une ouverture publique.
