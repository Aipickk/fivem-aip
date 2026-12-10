# aip_reparation

Kits de réparation de véhicules pour Qbox (ox_inventory, ox_target, ox_lib).

## Les kits
| Objet | Effet | Durée | Utilisations |
|---|---|---|---|
| Kit de réparation (`repairkit`) | Remet le moteur à 60 % pour pouvoir rouler, sans réparer la carrosserie | 15 s | 3 |
| Kit de réparation avancé (`advancedrepairkit`) | Répare tout : moteur, carrosserie, vitres, pneus | 25 s | 3 |

- Utilisable par tout le monde, à pied, près du véhicule (3,5 m). Le capot s'ouvre pendant la réparation.
- Les mécaniciens réparent **deux fois plus vite**.
- Chaque kit s'use : la barre d'usure est visible dans l'inventaire, et le kit est jeté après sa dernière utilisation.
- La réparation peut être annulée (touche X par défaut d'ox_lib).

## Où les trouver
Au comptoir « Fournitures de mécanique » de chaque garage (voir la ressource `aip_garages`), réservé aux employés du garage : ils achètent les kits et les revendent aux joueurs.

## Configuration
Tout se règle dans `config.lua` : durées, état du moteur après le kit simple, nombre d'utilisations, prix, emplacement et accès du comptoir.

## Installation
Les objets `repairkit` et `advancedrepairkit` de `ox_inventory/data/items.lua` doivent pointer vers ce script :
```lua
['repairkit'] = {
    label = "Kit de réparation",
    weight = 2500,
    stack = false,
    durability = true,
    consume = 0,
    server = { export = 'aip_reparation.repairkit' },
},
```
(même chose pour `advancedrepairkit` avec `aip_reparation.advancedrepairkit`).

---

# aip_reparation (English)

Vehicle repair kits for Qbox. The basic kit brings the engine back to 60% so the car can drive; the advanced kit fully repairs the vehicle. Each kit has 3 uses, mechanics repair twice as fast, and kits are sold at each garage supply counter (see aip_garages). Everything is configurable in `config.lua`.
