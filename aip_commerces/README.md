# aip_commerces — Commerces tenus par les joueurs / Player-owned shops

**Qbox · QBCore · ESX** — ox_lib, oxmysql, ox_inventory, ox_target ou/or qb-target

## Français

Les joueurs achètent un commerce, le remplissent avec leur propre marchandise, fixent leurs prix, recrutent des employés et encaissent les ventes, même quand ils ne sont pas connectés.

- **Comptoir** (Alt) : les clients achètent ce qui est en stock, en liquide ou par banque.
- **Bureau** (Alt) : achat du commerce, stock (coffre ox_inventory), prix, caisse (retrait / dépôt), ouverture / fermeture, employés (employé ou gérant), historique, renommage, revente à l'État.
- **Rangs** : employé (stock, dépôt), gérant (+ prix, retrait, ouverture, historique), propriétaire (+ employés, nom, revente).
- **Admin** : `/commerceadmin` pour créer un commerce à sa position, placer le comptoir et le bureau, modifier le nom et le prix, se téléporter, reprendre ou supprimer un commerce. Aucune coordonnée à écrire à la main.
- Taxe de l'État sur chaque vente, prix maximum, nombre de commerces par joueur et d'employés : tout se règle dans `config.lua`.
- Vérifications côté serveur (distance, droits, argent, stock) contre la triche.

### Installation
1. Placez `aip_commerces` dans `resources` et ajoutez `ensure aip_commerces` **après** ox_lib, oxmysql, ox_inventory et votre framework.
2. Les tables SQL sont créées toutes seules (ou importez `install/commerces.sql`).
3. En jeu : `/commerceadmin` → « Créer un commerce ici » au comptoir, puis « Placer le bureau ici » dans l'arrière-boutique.

Aucune modification de votre framework n'est nécessaire. Langue : `Locale = 'fr'` ou `'en'` dans `config.lua`.

## English

Players buy a shop, stock it with their own goods, set their prices, hire staff and earn from sales, even while offline.

- **Counter** (Alt): customers buy what is in stock, with cash or bank.
- **Office** (Alt): buy the shop, stock (ox_inventory stash), prices, till (withdraw / deposit), open / close, employees (employee or manager), history, rename, sell back to the state.
- **Ranks**: employee (stock, deposit), manager (+ prices, withdraw, open/close, history), owner (+ staff, name, sale).
- **Admin**: `/commerceadmin` to create a shop at your position, place the counter and the office, edit name and price, teleport, repossess or delete a shop. No coordinates to type by hand.
- State tax on each sale, max price, shops per player and employees: everything is in `config.lua`.
- Server-side checks (distance, permissions, money, stock) against cheating.

### Installation
1. Put `aip_commerces` in `resources` and add `ensure aip_commerces` **after** ox_lib, oxmysql, ox_inventory and your framework.
2. SQL tables are created automatically (or import `install/commerces.sql`).
3. In game: `/commerceadmin` → "Create a shop here" at the counter, then "Place the office here" in the back room.

No framework edit required. Language: `Locale = 'fr'` or `'en'` in `config.lua`.
