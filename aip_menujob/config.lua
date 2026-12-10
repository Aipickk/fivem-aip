return {
    -- Touche du menu métier (chaque joueur peut la changer dans Paramètres > Raccourcis clavier > FiveM)
    key = 'F6',

    -- Position du menu à l'écran : 'top-left', 'top-right', 'bottom-left' ou 'bottom-right'
    position = 'top-left',

    -- true = on peut aussi prendre / quitter son service depuis le F6.
    -- false = uniquement aux points de service (placés avec /pointservice).
    dutyInMenu = false,

    -- true = les patrons ont aussi « Gestion de l'entreprise » dans le F6.
    -- false = uniquement aux points de gestion (placés avec /pointservice).
    bossInMenu = false,

    -- Factures
    invoice = {
        maxAmount = 100000, -- montant maximum d'une facture
        distance = 3.0,     -- distance maximale avec le client (mètres)
    },

    -- Mécaniciens
    mechanic = {
        maxDistance = 3.5,        -- distance maximale avec le véhicule
        cleanDuration = 8000,     -- durée du nettoyage (millisecondes)
        impoundDuration = 10000,  -- durée de la mise en fourrière (millisecondes)
    },
}
