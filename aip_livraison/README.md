# aip_livraison — Parcel delivery job / Métier de livreur de colis

**[English](#english) · [Français](#français)**

---

## English

An immersive parcel delivery job: take a van at the depot, load the parcels yourself, drive to each address and carry every parcel to the front door.

### Features
- Works with **Qbox**, **QBCore** and **ESX Legacy** (detected automatically).
- **ox_target** or **qb-target** (detected automatically).
- **English and French** included, easy to translate (`locales/`).
- **Nothing to edit in your framework**: the job is created automatically (Qbox / QBCore), ESX gets a ready SQL file.
- Everything set in `config.lua`: depots, vans, pay, distances, durations, blips, animations…
- Depot clerk: go on/off duty, take a van, load a round, GPS, abandon.
- Service vans with deposit, plates, keys (qbx_vehiclekeys / qb-vehiclekeys) and fuel (ox_fuel, LegacyFuel, cdn-fuel, ps-fuel).
- Load the van yourself, then deliver door to door (Alt / target, no [E] prompts).
- Distance-based pay, round bonus, bonus per job grade, optional cooldown and hourly cap.
- Several depots, parcel piles and addresses placed in game by admins (`/deliveryadmin`).
- Menus that never block the player (command, key, radial menu).
- Every action checked on the server (job, duty, distances, own van).
- Open bridge files (`bridge/`) to adapt the script to any other system.

### Requirements
- OneSync (enabled by default on recent servers)
- [ox_lib](https://github.com/overextended/ox_lib)
- [ox_target](https://github.com/overextended/ox_target) **or** qb-target
- Qbox, QBCore or ESX Legacy

### Installation
1. Put the `aip_livraison` folder in your `resources` folder.
2. In `server.cfg`, **after** your framework, ox_lib and your target:
   ```
   ensure aip_livraison
   ```
3. **ESX only**: run `install/esx.sql` in your database.
4. Read `config.lua` and adjust what you want (language, job name, depot, pay…).
5. Restart the server.

The default depot is at the Elysian Island docks, ready to use. To add a depot, copy the depot block in `config.lua` and change its `id` and positions.

### Playing
1. Go to the depot clerk (Alt): **Go on duty**, then **Take a van**.
2. **Load a delivery round**, then carry the parcels one by one from the pile (Alt) to the back of the van (Alt).
3. Follow the GPS. At each address: take a parcel at the back of the van (Alt), walk to the door, **Deliver the parcel** (Alt).
4. Paid for each parcel, bonus at the end of the round. Store the van at the depot (Alt on the van) to get the deposit back.

Round menu: `/delivery` (key bindable in Settings > Key Bindings > FiveM).

### Admin
`/deliveryadmin` (ACE `group.admin` by default): add / delete parcel piles (inside a depot) and delivery addresses, teleport to them, reset to the lists of `config.lua`. Saved in `data/`.

### Exports (client)
```lua
exports['aip_livraison']:SpawnVan(1)     -- van #1 of Config.Van.models (at the depot)
exports['aip_livraison']:StartRound()
exports['aip_livraison']:ShowRoute()
exports['aip_livraison']:CancelRound()
exports['aip_livraison']:GetStatus()     -- nil or { loading, loaded, current, total, carrying, earned }
```
Replace `aip_livraison` with the folder name if you renamed it.

### Offer the job at the city hall (optional)
- **Qbox** (`qbx_cityhall/config/shared.lua`, `employment.jobs`): `courier = 'Courier'`
- **QBCore** (`qb-cityhall/config.lua`, `Config.AvailableJobs`): `['courier'] = { label = 'Courier', isManaged = false }`

### Support
Questions, bugs or ideas: contact us through the Tebex page of the script.

---

## Français

Un métier de livreur immersif : sortez un fourgon au dépôt, chargez vous-même les colis, roulez jusqu'à chaque adresse et portez chaque colis jusqu'à la porte.

### Fonctions
- Marche avec **Qbox**, **QBCore** et **ESX Legacy** (détection automatique).
- **ox_target** ou **qb-target** (détection automatique).
- **Français et anglais** inclus, facile à traduire (`locales/`).
- **Rien à modifier dans votre framework** : le métier est créé automatiquement (Qbox / QBCore), ESX a un fichier SQL prêt.
- Tout se règle dans `config.lua` : dépôts, fourgons, paie, distances, durées, blips, animations…
- Employé du dépôt : prendre / quitter son service, sortir un fourgon, charger une tournée, GPS, abandonner.
- Fourgons de service avec caution, plaques, clés (qbx_vehiclekeys / qb-vehiclekeys) et essence (ox_fuel, LegacyFuel, cdn-fuel, ps-fuel).
- On charge soi-même le fourgon, puis on livre de porte en porte (Alt / target, pas de bulles [E]).
- Paie selon la distance, prime de fin de tournée, bonus selon le rang, délai entre deux tournées et plafond par heure en option.
- Plusieurs dépôts ; piles de colis et adresses placées en jeu par les admins (`/deliveryadmin`).
- Menus qui ne bloquent jamais le joueur (commande, touche, menu radial).
- Chaque action est vérifiée par le serveur (métier, service, distances, fourgon du joueur).
- Fichiers « pont » ouverts (`bridge/`) pour adapter le script à n'importe quel autre système.

### Prérequis
- OneSync (activé par défaut sur les serveurs récents)
- [ox_lib](https://github.com/overextended/ox_lib)
- [ox_target](https://github.com/overextended/ox_target) **ou** qb-target
- Qbox, QBCore ou ESX Legacy

### Installation
1. Placez le dossier `aip_livraison` dans votre dossier `resources`.
2. Dans `server.cfg`, **après** votre framework, ox_lib et votre target :
   ```
   ensure aip_livraison
   ```
3. **ESX seulement** : exécutez `install/esx.sql` dans votre base de données.
4. Lisez `config.lua` et réglez ce que vous voulez (langue, nom du métier, dépôt, paie…). Pour le français : `Locale = 'fr'`.
5. Redémarrez le serveur.

Le dépôt par défaut est sur les docks d'Elysian Island, prêt à l'emploi. Pour ajouter un dépôt, copiez le bloc du dépôt dans `config.lua` et changez son `id` et ses positions.

### En jeu
1. Allez voir l'employé du dépôt (Alt) : **Prendre son service**, puis **Sortir un fourgon**.
2. **Charger une tournée**, puis portez les colis un par un de la pile (Alt) jusqu'à l'arrière du fourgon (Alt).
3. Suivez le GPS. À chaque adresse : prenez un colis à l'arrière du fourgon (Alt), marchez jusqu'à la porte, **Livrer le colis** (Alt).
4. Paie à chaque colis, prime à la fin de la tournée. Rangez le fourgon au dépôt (Alt sur le fourgon) pour récupérer la caution.

Menu de tournée : `/delivery` (touche à choisir dans Paramètres > Raccourcis > FiveM).

### Admin
`/deliveryadmin` (ACE `group.admin` par défaut) : ajouter / supprimer des piles de colis (dans un dépôt) et des adresses de livraison, s'y téléporter, revenir aux listes de `config.lua`. Enregistré dans `data/`.

### Exports (client)
```lua
exports['aip_livraison']:SpawnVan(1)     -- fourgon n°1 de Config.Van.models (au dépôt)
exports['aip_livraison']:StartRound()
exports['aip_livraison']:ShowRoute()
exports['aip_livraison']:CancelRound()
exports['aip_livraison']:GetStatus()     -- nil ou { loading, loaded, current, total, carrying, earned }
```
Remplacez `aip_livraison` par le nom du dossier si vous l'avez renommé.

### Proposer le métier à la mairie (facultatif)
- **Qbox** (`qbx_cityhall/config/shared.lua`, `employment.jobs`) : `courier = 'Livreur'`
- **QBCore** (`qb-cityhall/config.lua`, `Config.AvailableJobs`) : `['courier'] = { label = 'Livreur', isManaged = false }`

### Assistance
Questions, bugs ou idées : contactez-nous depuis la page Tebex du script.
