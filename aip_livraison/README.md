# aip_livraison

Métier de livreur de colis pour Qbox (métier `livreur`, proposé au PNJ des Services municipaux).

## Mise en place (admin)
1. `/pointservice livreur` : placez le point de **service**, le **garage** (= le dépôt de colis) et, si vous voulez, le vestiaire et le coffre.
2. `/adresselivraison` : placez au moins une **pile de colis** au dépôt (« Ajouter une pile de colis ici »), puis gérez les adresses de livraison (22 maisons au départ). « Ajouter une adresse ici » devant une porte, ou gauche/droite sur une adresse : « Y aller » / « Supprimer ». Enregistré dans `data/adresses.json`.

## Une tournée
1. Prendre son service au point de service (Alt).
2. Sortir un fourgon (GoPostal ou PostOP) au garage du dépôt.
3. F6 > « Charger une tournée » à côté du fourgon, puis chargez vous-même les 5 colis : Alt sur la pile > « Prendre un colis à charger », Alt à l'arrière du fourgon > « Ranger le colis dans le fourgon ». Une fois les 5 colis rangés, le GPS mène à la première adresse.
4. À l'adresse : Alt à l'arrière du fourgon > « Prendre un colis », marcher jusqu'à la porte, Alt > « Livrer le colis ».
5. Paie à chaque colis (selon la distance) sur le compte en banque, prime à la fin de la tournée.

F6 pendant une tournée : remettre le GPS, abandonner. Quitter son service, changer de métier, ranger ou perdre le fourgon arrête la tournée.
Réglages (nombre de colis, paie, durées…) dans `config.lua`.

---

# aip_livraison (English)

Parcel delivery job for Qbox (`livreur` job, offered at the city hall NPC).
Admin: `/pointservice livreur` (duty point + garage = depot), `/adresselivraison` (depot parcel piles + delivery addresses).
Round: go on duty, take a van at the depot garage, F6 > "Load a delivery round", carry the 5 parcels from the depot pile to the back of the van (Alt), then take each parcel from the back of the van (Alt) and deliver it at the door (Alt). Paid per parcel (distance-based) to the bank account, plus a bonus at the end. Settings in `config.lua`.
