-- ============================================================================================
--  aip_receleur - Fence & money laundering / Receleur et blanchiment d'argent
--  EN: Every setting is in this file. Nothing in your framework has to be edited.
--  FR : Tous les réglages sont dans ce fichier. Rien n'est à modifier dans votre framework.
-- ============================================================================================
return {
    -- EN: Language: 'auto' (follows the ox:locale convar), 'en' or 'fr'
    -- FR : Langue : 'auto' (suit la variable ox:locale), 'en' ou 'fr'
    Locale = 'auto',

    -- EN: Framework: 'auto', 'qbx' (Qbox), 'qb' (QBCore) or 'esx' (ESX Legacy)
    -- FR : Framework : 'auto', 'qbx' (Qbox), 'qb' (QBCore) ou 'esx' (ESX Legacy)
    Framework = 'auto',

    -- EN: Interaction system: 'auto', 'ox_target' or 'qb-target'
    -- FR : Système d'interaction : 'auto', 'ox_target' ou 'qb-target'
    Target = 'auto',

    -- EN: Inventory: 'auto', 'ox_inventory', 'qb' (qb-inventory / framework functions) or 'esx'
    -- FR : Inventaire : 'auto', 'ox_inventory', 'qb' (qb-inventory / fonctions du framework) ou 'esx'
    Inventory = 'auto',

    -- EN: Money display / FR : Affichage de l'argent
    Currency = { symbol = '$', after = false, separator = ' ' },

    -- EN: Print every sale and laundering in the server console / FR : Afficher chaque vente et blanchiment dans la console du serveur
    Log = true,

    -- EN: Admin commands to place / remove a fence where you stand (saved in data/fences.json)
    -- FR : Commandes admin pour placer / retirer un receleur là où vous êtes (enregistré dans data/fences.json)
    Commands = { add = 'receleur_ajouter', remove = 'receleur_supprimer' },
    AdminAce = 'group.admin',

    -- EN: Settings used for fences placed with the command / FR : Réglages des receleurs placés avec la commande
    PlacedFence = {
        label = 'Receleur',
        model = 's_m_y_dealer_01',
        scenario = 'WORLD_HUMAN_SMOKING',          -- EN: nil = standing still / FR : nil = immobile
        hours = { open = 21, close = 5 },          -- EN: in-game hours, nil = always open / FR : heures du jeu, nil = toujours ouvert
        buy = true,                                -- EN: buys items / FR : rachète des objets
        launder = true,                            -- EN: launders dirty money / FR : blanchit l'argent sale
    },

    -- EN: Fences written here (in addition to the ones placed in game). Coordinates = where a player stands.
    -- FR : Receleurs écrits ici (en plus de ceux placés en jeu). Coordonnées = position d'un joueur debout.
    Fences = {
        -- {
        --     label = 'Receleur des docks',
        --     coords = vec4(0.0, 0.0, 0.0, 0.0),
        --     model = 's_m_y_dealer_01',
        --     scenario = 'WORLD_HUMAN_SMOKING',
        --     hours = { open = 21, close = 5 },
        --     buy = true,
        --     launder = true,
        -- },
    },

    -- EN: Distance to spawn the fence ped / to talk to him / FR : Distance d'apparition du PNJ / pour lui parler
    SpawnDistance = 50.0,
    InteractDistance = 2.5,

    -- EN: Duration of the exchange animation (ms) / FR : Durée de l'animation d'échange (ms)
    ProgressDuration = 4000,

    Market = {
        -- EN: Where the money goes: 'cash' or 'bank' / FR : Où va l'argent : 'cash' (liquide) ou 'bank' (banque)
        account = 'cash',
        -- EN: Seconds between two sales for the same player / FR : Secondes entre deux ventes pour un même joueur
        cooldown = 60,
        -- EN: Price per unit. A price is drawn in this range at every server start (market of the day).
        -- FR : Prix à l'unité. Un prix est tiré dans cette fourchette à chaque démarrage du serveur (cours du jour).
        items = {
            goldbar = { min = 120, max = 160 },
            diamond = { min = 70, max = 100 },
            electronickit = { min = 50, max = 80 },
            -- rolex = { min = 90, max = 130 },
        },
    },

    Laundering = {
        -- EN: 'auto' (item on Qbox/QBCore, account on ESX), 'item' or 'account'
        -- FR : 'auto' (objet sur Qbox/QBCore, compte sur ESX), 'item' (objet) ou 'account' (compte)
        mode = 'auto',
        item = 'markedbills',       -- EN: dirty money item / FR : objet d'argent sale
        worthKey = 'worth',         -- EN: metadata holding the value / FR : métadonnée qui contient la valeur
        defaultWorth = 250,         -- EN: value of a bill with no value written on it / FR : valeur d'une liasse sans valeur inscrite
        account = 'black_money',    -- EN: dirty money account (ESX) / FR : compte d'argent sale (ESX)
        payAccount = 'cash',        -- EN: clean money goes to / FR : l'argent propre va sur
        rate = 70,                  -- EN: % given back to the player / FR : % rendu au joueur
        maxPerVisit = 25000,        -- EN: maximum laundered per visit (0 = no limit) / FR : maximum blanchi par visite (0 = sans limite)
        cooldown = 600,             -- EN: seconds between two launderings / FR : secondes entre deux blanchiments
    },

    Police = {
        jobs = { 'police' },        -- EN: police job names / FR : noms des métiers de police
        jobTypes = { 'leo' },       -- EN: Qbox / QBCore job types counted as police / FR : types de métier comptés comme police
        onDutyOnly = true,
        minimum = 0,                -- EN: police needed online to trade / FR : policiers nécessaires en ligne pour échanger
        alertChance = 0,            -- EN: % chance to alert the police after a deal / FR : % de chance d'alerter la police après un échange
        blipTime = 60,              -- EN: seconds the alert zone stays on the map / FR : secondes d'affichage de la zone d'alerte
    },
}
