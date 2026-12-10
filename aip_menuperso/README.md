# aip_menuperso

Menu personnel sur **F5** (touche modifiable dans Paramètres → Raccourcis clavier → FiveM). Comme le F6, le menu ne bloque pas le personnage : flèches pour choisir, Entrée pour valider, Retour arrière pour revenir ou fermer.

## Contenu
- Nom du personnage et numéro de citoyen.
- **Argent liquide** sur soi (il n'est pas affiché dans le HUD).
- **Donner de l'argent** liquide à une personne proche (3 m) : petite animation de don pour les deux joueurs, notification des deux côtés.
- **Mes papiers** : pour chaque papier présent dans l'inventaire (carte d'identité, permis de conduire, permis de port d'arme, carte d'avocat) : *Montrer* à la personne la plus proche ou *Regarder* soi-même. L'affichage est celui de `qbx_idcard` (Retour arrière pour fermer la carte). La photo est prise à la première utilisation.
- **Métier et rang**, statut de service et salaire.

## Réglages (`config.lua`)
Touche, position du menu, distance et montant maximum des dons, distance pour montrer ses papiers, liste des papiers.

## Dépendances
`ox_lib`, `qbx_core`, `ox_inventory`, `qbx_idcard`.

---

# aip_menuperso (English)

Personal menu on **F5** (can be changed in Settings → Key Bindings → FiveM). Like F6, it does not block the character: arrows to choose, Enter to confirm, Backspace to go back or close.

## Content
- Character name and citizen ID.
- **Cash** carried (not shown in the HUD).
- **Give money**: give cash to someone nearby (3 m), with a short give animation and notifications on both sides.
- **My papers**: for each paper in the inventory (ID card, driver licence, weapon licence, lawyer pass): *Show* to the closest person or *Look* at it yourself. Uses the `qbx_idcard` display (Backspace to close the card). The photo is taken on first use.
- **Job and grade**, duty status and salary.

## Settings (`config.lua`)
Key, menu position, give distance and maximum amount, show distance, list of papers.

## Dependencies
`ox_lib`, `qbx_core`, `ox_inventory`, `qbx_idcard`.
