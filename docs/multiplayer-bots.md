# Bots dans les parties en ligne (#2363)

## Approche retenue : un appareil publie les coups des bots

Deux approches étaient possibles.

| Approche | Limite |
|---|---|
| Chaque appareil calcule le coup du bot | Deux versions de l'app (ou deux IA différentes) divergent sans le voir. |
| **Un appareil calcule et publie le coup** (retenue) | Il faut un remplaçant si cet appareil s'absente. |

Le coup d'un bot voyage comme un coup normal (`game_moves/{salle}/{index}`). Les
règles RTDB refusent d'écraser un index : si deux appareils écrivent le même, le
premier gagne et l'autre relit.

## Hôte lent ou en arrière-plan

L'hôte joue après 0,9 s. Sinon, chaque autre joueur prend le relais à son tour,
8 s plus tard par rang (`BotDriver`). Il n'y a pas d'élection d'hôte à maintenir.

## Niveau et profil

La salle fixe un niveau pour tous les bots (`OnlineTableConfig.botLevel`). À la
Coinche, le caractère (prudent, risqué, bluffeur) dépend du siège.

## Limite connue : la graine partagée

Toutes les donnes viennent d'une graine connue de chaque appareil. **Un client
modifié peut donc connaître toutes les mains**, et peut aussi choisir le coup d'un
bot (légal, jamais illégal). Acceptable tant que les parties ne rapportent pas
d'argent réel. Corriger demande que le serveur distribue et ne révèle à chacun que
sa main (Cloud Functions).
