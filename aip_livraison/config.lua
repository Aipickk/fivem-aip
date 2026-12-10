return {
    -- Nom du métier (qbx_core/shared/jobs.lua)
    job = 'livreur',

    -- Le dépôt = les points « garage » du métier livreur, placés avec /pointservice livreur.
    -- Distance maximale (mètres) entre le joueur et un dépôt pour charger une tournée.
    depotDistance = 40.0,

    -- Distance maximale entre le joueur et son fourgon de service pour charger une tournée
    vanDistance = 15.0,

    -- Nombre de colis par tournée
    parcelsPerRound = 5,

    -- Les adresses d'une tournée sont choisies à moins de cette distance (mètres) du dépôt.
    -- S'il n'y en a pas assez, les plus proches sont prises.
    maxAddressDistance = 3000.0,

    -- Durées (millisecondes)
    loadParcelDuration = 1500, -- ranger un colis dans le fourgon au dépôt
    deliverDuration = 2500, -- remise du colis à la porte

    -- Paie, versée sur le compte en banque ('bank') ou en liquide ('cash') à chaque colis livré :
    -- base + (distance depuis l'arrêt précédent en mètres × perMeter), arrondi.
    pay = {
        account = 'bank',
        base = 60,
        perMeter = 0.04,
        roundBonus = 150, -- prime quand toute la tournée est livrée
    },

    -- Blip du dépôt sur la carte (visible par les livreurs seulement)
    depotBlip = { sprite = 478, colour = 5, scale = 0.8 },

    -- Pile de colis posée au dépôt (placée avec /adresselivraison)
    pileModel = 'prop_boxpile_07d',

    -- Colis porté dans les bras
    parcel = {
        model = 'hei_prop_heist_box',
        dict = 'anim@heists@box_carry@',
        anim = 'idle',
        bone = 60309,
        offset = vec3(0.025, 0.08, 0.255),
        rotation = vec3(-145.0, 290.0, 0.0),
    },

    -- Adresses de livraison de départ (portes d'entrée de maisons).
    -- Dès qu'une adresse est ajoutée ou supprimée en jeu avec /adresselivraison,
    -- la liste est enregistrée dans data/adresses.json et remplace celle-ci.
    addresses = {
        vec3(495.25, -1823.31, 28.87),
        vec3(311.99, -1956.12, 24.62),
        vec3(1193.67, -1656.54, 43.03),
        vec3(179.29, -1923.98, 21.37),
        vec3(-64.58, -1449.61, 32.52),
        vec3(-138.22, -1470.78, 36.99),
        vec3(-884.14, -1072.51, 2.53),
        vec3(-1134.11, -1050.19, 2.15),
        vec3(-1089.85, -1680.31, 4.67),
        vec3(960.01, -669.94, 58.45),
        vec3(1240.51, -601.62, 69.78),
        vec3(1098.57, -464.54, 67.32),
        vec3(69.43, -56.69, 73.02),
        vec3(-102.84, -11.91, 70.52),
        vec3(-332.97, 57.08, 54.43),
        vec3(-1009.5, 479.12, 79.59),
        vec3(-371.74, 343.46, 109.94),
        vec3(-174.65, 502.47, 137.42),
        vec3(1435.45, 3657.04, 34.4),
        vec3(1808.93, 3907.97, 33.74),
        vec3(-480.95, 6266.33, 13.63),
        vec3(-280.54, 6350.67, 32.6),
    },
}
