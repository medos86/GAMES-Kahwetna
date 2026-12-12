# Cloud Functions — forfait Chkobba (#1688)

Déploiement (une fois, depuis la racine du dépôt) :

    cd functions && npm install && cd ..
    firebase deploy --only functions,database

La base RTDB doit être activée dans le projet igua-fans, région europe-west1.
Les règles RTDB sont dans `database.rules.json` : chaque joueur n'écrit que sa présence.
