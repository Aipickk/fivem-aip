# aip_hud

HUD minimaliste et personnalisable pour Qbox.

## Affichage
- **À pied** : santé, armure, faim, soif.
- **En véhicule** : vitesse, carburant, état du véhicule, ceinture (rouge clignotante si elle n'est pas attachée).
- Par défaut, les jauges pleines et l'armure à 0 sont cachées. Une jauge sous 20 % devient rouge et clignote.

## Personnalisation (par chaque joueur)
Ouvrir l'éditeur :
- la commande `/hud`,
- le menu radial → « Modifier le HUD »,
- ou une touche à choisir dans Paramètres → Raccourcis clavier → FiveM.

Dans l'éditeur : déplacer les blocs à la souris, choisir les éléments affichés, le style (cercles ou barres), les couleurs, la taille, l'opacité, la disposition, l'unité de vitesse et l'affichage de la minicarte.
Les réglages sont enregistrés sur le PC du joueur. `/hud reset` remet tout par défaut.

## Configuration
Voir `config.lua` : commande, touche par défaut, menu radial, réglages par défaut.

## Pour les autres scripts
`exports.aip_hud:SetHidden(true)` cache le HUD, `exports.aip_hud:SetHidden(false)` le réaffiche.

---

# aip_hud (English)

Minimal, customizable HUD for Qbox. Shows health, armor, hunger and thirst on foot, plus speed, fuel, vehicle condition and seatbelt in vehicles.
Players open the editor with `/hud`, the radial menu, or a key binding (Settings → Key Bindings → FiveM). Settings are saved per player; `/hud reset` restores the defaults.
