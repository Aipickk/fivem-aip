return {
    -- Commande qui ouvre l'éditeur du HUD (« /hud », et « /hud reset » pour tout remettre par défaut)
    command = 'hud',

    -- Touche par défaut pour ouvrir l'éditeur ('' = aucune ; chaque joueur peut en choisir une
    -- dans Paramètres > Raccourcis clavier > FiveM)
    defaultKey = '',

    -- Ajoute « Modifier le HUD » dans le menu radial (ox_lib / qbx_radialmenu)
    radialMenu = true,

    -- Cache les barres de santé et d'armure d'origine de GTA sous la minicarte
    hideDefaultBars = true,

    -- Fréquence de mise à jour (en millisecondes)
    refreshOnFoot = 400,
    refreshInVehicle = 100,

    -- Réglages par défaut de chaque joueur (tant qu'il n'a rien modifié).
    -- Positions en % de l'écran : x = depuis la gauche, y = depuis le haut.
    defaults = {
        style = 'circles',      -- 'circles' (cercles) ou 'bars' (barres)
        colors = 'color',       -- 'color' (couleurs) ou 'mono' (blanc uniquement)
        scale = 1.0,            -- taille : de 0.6 à 1.6
        opacity = 1.0,          -- opacité : de 0.3 à 1.0
        speedUnit = 'kmh',      -- 'kmh' ou 'mph'
        autoHide = true,        -- cache les jauges pleines et l'armure à 0
        minimap = 'always',     -- 'always' (toujours) ou 'vehicle' (seulement en véhicule)
        groups = {
            status  = { x = 16.2, y = 93.0, dir = 'row' },
            vehicle = { x = 78.0, y = 88.0, dir = 'row' },
        },
        show = {
            health = true,
            armor = true,
            hunger = true,
            thirst = true,
            speed = true,
            fuel = true,
            engine = true,
            seatbelt = true,
        },
    },
}
