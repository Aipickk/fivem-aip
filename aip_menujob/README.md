# aip_menujob

Menu métier sur **F6** (touche modifiable dans Paramètres → Raccourcis clavier → FiveM). Le menu ne bloque pas le personnage : flèches pour choisir, Entrée pour valider, Retour arrière pour fermer.

## Pour tous les métiers
- Statut du service (le service se prend aux points de service de `aip_service` ; `dutyInMenu = true` dans `config.lua` pour le remettre dans le F6).
- **Facturer** une personne proche (en service) : elle accepte ou refuse, l'argent part de sa banque vers le compte de l'entreprise.
- Gestion de l'entreprise : aux points de gestion de `aip_service` (`bossInMenu = true` dans `config.lua` pour l'avoir aussi dans le F6).

## Mécaniciens (en service)
- Réparer avec un kit simple ou avancé de l'inventaire (`aip_reparation`).
- Nettoyer le véhicule le plus proche.
- Mettre un véhicule vide en fourrière (un véhicule de joueur se récupère à la fourrière).

## Dépanneurs (en service)
- Activer / désactiver les missions de remorquage.
- Remorquer / décharger (au volant du plateau). Aussi disponible pour les mécaniciens.

## Ajouter un métier
Créer un fichier dans `client/jobs/`, l'ajouter au `fxmanifest.lua`, puis :
```lua
JobMenu.register('type_ou_nom_du_metier', function(job)
    return { { title = 'Mon action', icon = 'star', onSelect = function() end } }
end)
```

---

# aip_menujob (English)

Job menu on **F6**: duty toggle, invoices paid into the business account, boss management, plus job-specific actions (mechanics: repair with kits, clean, impound). New jobs are added with `JobMenu.register` in `client/jobs/`.
