return {
    -- Distance maximale (en mètres) entre le joueur et le véhicule à réparer
    maxDistance = 3.5,

    -- Les mécaniciens réparent plus vite : 0.5 = deux fois plus vite
    mechanicSpeedMultiplier = 0.5,

    kits = {
        -- Kit simple : remet le moteur en état de rouler, sans toucher à la carrosserie
        basic = {
            item = 'repairkit',
            duration = 15000,   -- durée de la réparation (millisecondes)
            engineTarget = 60,  -- état du moteur après réparation (en %)
            full = false,
            uses = 3,           -- nombre d'utilisations avant que le kit soit usé
            price = 250,        -- prix au comptoir des mécaniciens
        },
        -- Kit avancé : répare tout (moteur, carrosserie, vitres, pneus)
        advanced = {
            item = 'advancedrepairkit',
            duration = 25000,
            full = true,
            uses = 3,
            price = 750,
        },
    },

    -- Ancien comptoir unique (désactivé : chaque garage a maintenant son comptoir, voir aip_garages)
    shop = {
        enabled = false,
        coords = vec3(-323.30, -128.79, 39.02),
        radius = 1.0,
        groups = { mechanic = 0 }, -- réservé aux mécaniciens (mettre nil pour l'ouvrir à tout le monde)
    },
}
