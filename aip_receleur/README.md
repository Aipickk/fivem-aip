# aip_receleur

**FR** — Receleur et blanchiment d'argent pour Qbox, QBCore et ESX.
**EN** — Fence and money laundering for Qbox, QBCore and ESX.

---

## Français

### Fonctions
- PNJ receleur discret, avec horaires d'ouverture (heures du jeu).
- Rachète les objets de votre choix (lingots d'or, diamants, kits électroniques…), avec un **cours du jour** tiré à chaque démarrage du serveur.
- Blanchit l'argent sale : liasses `markedbills` avec leur valeur (Qbox / QBCore) ou compte `black_money` (ESX), avec commission et plafond par visite.
- Placement en jeu par un admin : `/receleur_ajouter` et `/receleur_supprimer` (aucune coordonnée à chercher).
- Police : minimum de policiers en ligne et alerte avec zone sur la carte (optionnels).
- Délais entre deux ventes / blanchiments, toutes les vérifications faites côté serveur.
- Textes en français et en anglais. Tout se règle dans `config.lua`, rien à modifier dans votre framework.

### Dépendances
- `ox_lib`, OneSync
- `ox_target` ou `qb-target`
- `qbx_core`, `qb-core` ou `es_extended`
- Inventaire : `ox_inventory`, `qb-inventory` ou l'inventaire ESX

### Installation
1. Placez le dossier `aip_receleur` dans `resources`.
2. Ajoutez `ensure aip_receleur` dans `server.cfg`, après votre framework, `ox_lib` et votre inventaire.
3. Réglez `config.lua` (prix, commission, horaires, police…).
4. En jeu, en tant qu'admin, placez-vous à l'endroit voulu et tapez `/receleur_ajouter`.

### Fichiers modifiables
`config.lua`, `locales/*.json`, `bridge/*.lua` (pour brancher un autre dispatch, inventaire ou webhook Discord) et `data/fences.json`.

---

## English

### Features
- Discreet fence ped with opening hours (in-game time).
- Buys the items you choose (gold bars, diamonds, electronic kits…) with a **market of the day** drawn at every server start.
- Launders dirty money: `markedbills` stacks with their value (Qbox / QBCore) or the `black_money` account (ESX), with a fee and a per-visit limit.
- In-game placement by admins: `/receleur_ajouter` and `/receleur_supprimer` (no coordinates to look up).
- Police: minimum officers online and an alert with a map zone (optional).
- Cooldowns between deals, every check done server side.
- French and English texts. Everything is set in `config.lua`, nothing to edit in your framework.

### Dependencies
- `ox_lib`, OneSync
- `ox_target` or `qb-target`
- `qbx_core`, `qb-core` or `es_extended`
- Inventory: `ox_inventory`, `qb-inventory` or the ESX inventory

### Installation
1. Put the `aip_receleur` folder in `resources`.
2. Add `ensure aip_receleur` to `server.cfg`, after your framework, `ox_lib` and your inventory.
3. Adjust `config.lua` (prices, fee, hours, police…).
4. In game, as an admin, stand where you want the fence and type `/receleur_ajouter`.

### Editable files
`config.lua`, `locales/*.json`, `bridge/*.lua` (to plug another dispatch, inventory or a Discord webhook) and `data/fences.json`.
