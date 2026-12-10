return {
    -- Touche du menu personnel (chaque joueur peut la changer dans Paramètres > Raccourcis clavier > FiveM)
    key = 'F5',

    -- Position du menu à l'écran : 'top-left', 'top-right', 'bottom-left' ou 'bottom-right'
    position = 'top-left',

    -- Donner de l'argent liquide
    give = {
        distance = 3.0,    -- distance maximale avec la personne (mètres)
        max = 100000,      -- montant maximum en une fois
    },

    -- Montrer ses papiers à la personne la plus proche
    showDistance = 3.0,

    -- Papiers affichés dans le menu (seulement ceux que le joueur a dans son inventaire).
    -- Les cartes elles-mêmes viennent de qbx_idcard (données à la création du personnage
    -- ou achetées aux Services municipaux).
    cards = {
        { item = 'id_card',        icon = 'id-card' },
        { item = 'driver_license', icon = 'car' },
        { item = 'weaponlicense',  icon = 'gun' },
        { item = 'lawyerpass',     icon = 'scale-balanced' },
    },
}
