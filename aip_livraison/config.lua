-- ============================================================================================
--  aip_livraison - Parcel delivery job / Métier de livreur de colis
--  EN: Every setting of the job is in this file. Nothing in your framework has to be edited.
--  FR : Tous les réglages du métier sont dans ce fichier. Rien n'est à modifier dans votre framework.
-- ============================================================================================
return {
    -- EN: Language: 'auto' (follows the ox:locale convar), 'en' or 'fr'
    -- FR : Langue : 'auto' (suit la variable ox:locale), 'en' ou 'fr'
    Locale = 'fr',

    -- EN: Framework: 'auto', 'qbx' (Qbox), 'qb' (QBCore) or 'esx' (ESX Legacy)
    -- FR : Framework : 'auto', 'qbx' (Qbox), 'qb' (QBCore) ou 'esx' (ESX Legacy)
    Framework = 'auto',

    -- EN: Interaction system: 'auto', 'ox_target' or 'qb-target'
    -- FR : Système d'interaction : 'auto', 'ox_target' ou 'qb-target'
    Target = 'auto',

    -- EN: Money display: symbol, placed after the amount or not, thousands separator ('' = none)
    -- FR : Affichage de l'argent : symbole, placé après le montant ou non, séparateur des milliers ('' = aucun)
    Currency = { symbol = '$', after = false, separator = ',' },

    -- ----------------------------------------------------------------------------------------
    -- EN: Job / FR : Métier
    -- ----------------------------------------------------------------------------------------
    Job = {
        -- EN: false = anyone can deliver parcels, no job needed (temp work)
        -- FR : false = tout le monde peut livrer, sans métier (job intérim)
        required = true,

        -- EN: Job name (must match your framework if the job already exists)
        -- FR : Nom du métier (doit correspondre à votre framework si le métier existe déjà)
        name = 'livreur',

        -- EN: The player must be on duty to work (Qbox / QBCore only, ESX has no duty)
        -- FR : Le joueur doit être en service pour travailler (Qbox / QBCore seulement, ESX n'a pas de service)
        requireDuty = true,

        -- EN: The depot clerk lets couriers go on / off duty
        -- FR : L'employé du dépôt permet aux livreurs de prendre / quitter leur service
        dutyAtDepot = true,

        -- EN: Create the job automatically at start if it does not exist (Qbox / QBCore).
        --     ESX: run install/esx.sql once instead.
        -- FR : Créer le métier automatiquement au démarrage s'il n'existe pas (Qbox / QBCore).
        --      ESX : exécutez plutôt install/esx.sql une fois.
        create = true,

        -- EN: Used only when the job is created automatically / FR : Utilisé seulement si le métier est créé automatiquement
        label = 'Courier',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            [0] = { name = 'Trainee', payment = 20 },
            [1] = { name = 'Courier', payment = 30 },
            [2] = { name = 'Senior courier', payment = 40 },
            [3] = { name = 'Manager', payment = 60, isboss = true },
        },
    },

    -- ----------------------------------------------------------------------------------------
    -- EN: Depots (add as many as you want) / FR : Dépôts (ajoutez-en autant que vous voulez)
    -- ----------------------------------------------------------------------------------------
    Depots = {
        {
            -- EN: Unique id of the depot (used to link parcel piles to it)
            -- FR : Identifiant unique du dépôt (sert à lier les piles de colis au dépôt)
            id = 'docks',

            -- EN: Centre of the depot and radius in which a round can be loaded and the van stored
            -- FR : Centre du dépôt et rayon dans lequel on peut charger une tournée et ranger le fourgon
            coords = vec3(1207.0, -3117.0, 5.5),
            radius = 40.0,

            -- EN: Map blip. visibleTo = 'job' (couriers only) or 'all'
            -- FR : Blip sur la carte. visibleTo = 'job' (livreurs seulement) ou 'all' (tout le monde)
            blip = { enabled = true, sprite = 478, colour = 5, scale = 0.8, visibleTo = 'job' },

            -- EN: Depot clerk (duty, vans, rounds). model = false: no ped, just an interaction zone at coords
            -- FR : Employé du dépôt (service, fourgons, tournées). model = false : pas de PNJ, juste une zone d'interaction
            clerk = { model = 's_m_m_postal_01', coords = vec4(1208.39, -3115.42, 5.34, 90.0), scenario = 'WORLD_HUMAN_CLIPBOARD' },

            -- EN: Van spawn points (the first free one is used)
            -- FR : Points de sortie des fourgons (le premier libre est utilisé)
            vanSpawns = {
                vec4(1204.77, -3116.75, 5.54, 358.9),
            },

            -- EN: Default parcel piles. Once you edit piles in game (admin command), the saved list replaces these.
            -- FR : Piles de colis par défaut. Dès que vous modifiez les piles en jeu (commande admin), la liste enregistrée remplace celle-ci.
            piles = {
                vec4(1209.70, -3119.91, 5.54, 90.39),
            },
        },
    },

    -- ----------------------------------------------------------------------------------------
    -- EN: Service van / FR : Fourgon de service
    -- ----------------------------------------------------------------------------------------
    Van = {
        -- EN: Vans offered by the clerk / FR : Fourgons proposés par l'employé
        models = {
            { model = 'boxville2', label = 'GoPostal' },
            { model = 'boxville4', label = 'PostOP' },
        },

        -- EN: Deposit taken when the van is taken out, given back when it is stored (0 = free)
        -- FR : Caution prise à la sortie du fourgon, rendue quand il est rangé (0 = gratuit)
        deposit = 0,
        depositAccount = 'bank', -- 'bank' or/ou 'cash'

        -- EN: Plate prefix (8 characters max with the random digits)
        -- FR : Début de la plaque (8 caractères maximum avec les chiffres au hasard)
        platePrefix = 'POST',

        -- EN: Fuel script: 'auto', 'ox_fuel', 'LegacyFuel', 'cdn-fuel', 'ps-fuel' or 'none'
        -- FR : Script d'essence : 'auto', 'ox_fuel', 'LegacyFuel', 'cdn-fuel', 'ps-fuel' ou 'none'
        fuel = 'auto',

        -- EN: Keys script: 'auto', 'qbx_vehiclekeys', 'qb-vehiclekeys' or 'none' (other scripts: edit bridge/server.lua)
        -- FR : Script de clés : 'auto', 'qbx_vehiclekeys', 'qb-vehiclekeys' ou 'none' (autres scripts : modifiez bridge/server.lua)
        keys = 'auto',

        -- EN: Put the player in the van when it is taken out (false = he walks to it)
        -- FR : Mettre le joueur dans le fourgon à sa sortie (false = il marche jusqu'à lui)
        warpIntoVan = false,

        -- EN: Rear doors opened when a parcel is taken or stored / FR : Portes arrière ouvertes quand on prend ou range un colis
        rearDoors = { 2, 3 },
    },

    -- ----------------------------------------------------------------------------------------
    -- EN: Delivery round / FR : Tournée de livraison
    -- ----------------------------------------------------------------------------------------
    Round = {
        parcels = 5,                  -- EN: parcels per round / FR : colis par tournée
        maxAddressDistance = 3000.0,  -- EN: addresses picked within this distance of the depot / FR : adresses choisies à moins de cette distance du dépôt
        cooldown = 0,                 -- EN: seconds to wait between two rounds / FR : secondes d'attente entre deux tournées
        setWaypoint = true,           -- EN: set the GPS waypoint to each address / FR : placer le GPS sur chaque adresse
        loadDuration = 1500,          -- EN: ms to store a parcel in the van / FR : ms pour ranger un colis dans le fourgon
        deliverDuration = 2500,       -- EN: ms to hand over a parcel / FR : ms pour remettre un colis
        progress = 'bar',             -- 'bar' or/ou 'circle'
        stopBlip = { sprite = 478, colour = 5, scale = 0.85, route = true, routeColour = 5 },
    },

    -- ----------------------------------------------------------------------------------------
    -- EN: Pay, per delivered parcel: base + (distance from previous stop in metres x perMeter)
    -- FR : Paie, par colis livré : base + (distance depuis l'arrêt précédent en mètres x perMeter)
    -- ----------------------------------------------------------------------------------------
    Pay = {
        account = 'bank',  -- 'bank' or/ou 'cash'
        base = 60,
        perMeter = 0.04,
        roundBonus = 150,  -- EN: bonus when the whole round is delivered / FR : prime quand toute la tournée est livrée

        -- EN: Extra pay in % per job grade (only when Job.required = true)
        -- FR : Paie en plus, en %, selon le rang dans le métier (seulement si Job.required = true)
        gradeBonus = { [0] = 0, [1] = 10, [2] = 20, [3] = 30 },

        -- EN: Maximum earned per hour and per character (0 = no limit)
        -- FR : Gain maximum par heure et par personnage (0 = pas de limite)
        maxPerHour = 0,
    },

    -- ----------------------------------------------------------------------------------------
    -- EN: Distances in metres (server checks and interactions) / FR : Distances en mètres (contrôles serveur et interactions)
    -- ----------------------------------------------------------------------------------------
    Distances = {
        van = 15.0,        -- EN: player <-> van to load a round / FR : joueur <-> fourgon pour charger une tournée
        vanRear = 8.0,     -- EN: player <-> van to take / store a parcel / FR : joueur <-> fourgon pour prendre / ranger un colis
        pile = 4.0,        -- EN: player <-> parcel pile / FR : joueur <-> pile de colis
        door = 5.0,        -- EN: player <-> front door to deliver / FR : joueur <-> porte pour livrer
        doorZone = 1.6,    -- EN: size of the door interaction zone / FR : taille de la zone d'interaction de la porte
        target = 2.5,      -- EN: interaction distance / FR : distance d'interaction
        pileTarget = 3.0,  -- EN: interaction distance of the piles / FR : distance d'interaction des piles
        behindVan = -1.0,  -- EN: how far behind the van centre the player must stand / FR : à quelle distance derrière le centre du fourgon se placer
        admin = 10.0,      -- EN: admin <-> placed point / FR : admin <-> point placé
    },

    -- ----------------------------------------------------------------------------------------
    -- EN: Parcel carried in the arms / FR : Colis porté dans les bras
    -- ----------------------------------------------------------------------------------------
    Carry = {
        model = 'hei_prop_heist_box',
        dict = 'anim@heists@box_carry@',
        anim = 'idle',
        bone = 60309,
        offset = vec3(0.025, 0.08, 0.255),
        rotation = vec3(-145.0, 290.0, 0.0),
        -- EN: Controls disabled while carrying (sprint, jump, enter vehicle, attack, aim, melee)
        -- FR : Touches bloquées en portant un colis (courir, sauter, monter en véhicule, attaquer, viser, corps à corps)
        disableControls = { 21, 22, 23, 24, 25, 140 },
    },

    -- EN: Prop of the parcel piles at the depot / FR : Objet des piles de colis au dépôt
    PileModel = 'prop_boxpile_07d',

    -- ----------------------------------------------------------------------------------------
    -- EN: Round menu (start / GPS / cancel). It never blocks the player.
    -- FR : Menu de tournée (charger / GPS / abandonner). Il ne bloque jamais le joueur.
    -- ----------------------------------------------------------------------------------------
    Menu = {
        command = 'delivery', -- EN: false = no command / FR : false = pas de commande
        -- EN: Default key ('' = none, players can bind it in Settings > Key Bindings > FiveM)
        -- FR : Touche par défaut ('' = aucune, les joueurs peuvent la choisir dans Paramètres > Raccourcis > FiveM)
        key = '',
    },

    -- EN: Radial menu entry: 'none', 'ox_lib' or 'qb' (qb-radialmenu / qbx_radialmenu)
    -- FR : Entrée dans le menu radial : 'none', 'ox_lib' ou 'qb' (qb-radialmenu / qbx_radialmenu)
    RadialMenu = 'none',

    -- EN: Admin command (parcel piles and delivery addresses) and ACE group allowed to use it
    -- FR : Commande admin (piles de colis et adresses de livraison) et groupe ACE autorisé
    Admin = { command = 'deliveryadmin', ace = 'group.admin' },

    -- ----------------------------------------------------------------------------------------
    -- EN: Default delivery addresses (house front doors, base game map).
    --     Once an address is added or removed in game, data/addresses.json replaces this list
    --     (the admin menu can reset it back to this list).
    -- FR : Adresses de livraison par défaut (portes d'entrée de maisons, carte de base du jeu).
    --      Dès qu'une adresse est ajoutée ou supprimée en jeu, data/addresses.json remplace cette liste
    --      (le menu admin peut revenir à cette liste).
    -- ----------------------------------------------------------------------------------------
    Addresses = {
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
