# aip_service

Points des métiers pour Qbox, placés en jeu par les admins uniquement.

| Point | Qui le voit (avec Alt) | Effet |
|---|---|---|
| Service | Employés du métier | Prendre / finir son service (prise de service uniquement à ces points) |
| Gestion | Patron du métier | Menu de gestion de l'entreprise (employés, promotions) |
| Coffre | Employés en service | Coffre partagé de l'entreprise |
| Comptoir | Employés en service | Achat des fournitures du métier (métiers listés dans `config.shops`) |
| Garage | Employés en service | Sortir un véhicule de service (`config.vehicles`), le ranger avec Alt sur le véhicule |
| Vestiaire | Employés | Tenues de travail (créées en jeu par l'admin, sinon celles d'illenium-appearance) |

## Placer les points
Commande admin `/pointservice` (ou `/pointservice <métier>`, ex. `/pointservice police`).
Placez-vous face à l'endroit voulu et choisissez « Ajouter … ici » : le point est mis juste devant vous.
Chaque point de la liste se règle avec gauche/droite : « Y aller » ou « Supprimer ».
Le menu ne bloque pas le personnage. Les points sont enregistrés dans `data/points.json`.

Tenues : habillez-vous en jeu puis « Enregistrer ma tenue actuelle pour ce métier » (choix du rang minimum).
Les patrons ne peuvent ni placer ni déplacer de points : seul le serveur, sur demande d'un admin, les modifie.

---

# aip_service (English)

Admin-placed job points for Qbox (`/pointservice`): duty points (the only places to go on duty), management points (boss only), shared business stashes and supply counters. Bosses cannot move or create points.
