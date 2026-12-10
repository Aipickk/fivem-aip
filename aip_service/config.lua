return {
    -- Taille de la zone d'interaction (Alt) autour de chaque point
    radius = 1.2,

    -- Distance maximale (mètres) entre le joueur et un point pour pouvoir prendre son service
    maxDutyDistance = 4.0,

    -- Coffre d'entreprise (un par métier, partagé par tous ses points de coffre)
    stash = { slots = 50, weight = 200000 },

    -- Il faut être en service pour ouvrir le coffre, le comptoir et sortir un véhicule de service
    requireDutyForStash = true,

    -- Distance maximale entre un véhicule de service et un garage de son métier pour le ranger
    garageStoreDistance = 25.0,

    -- Articles vendus au comptoir de fournitures, par métier.
    -- Un métier absent de cette liste n'a pas de comptoir.
    shops = {
        mecano_burton = { { name = 'repairkit', price = 250 }, { name = 'advancedrepairkit', price = 750 } },
        mecano_paleto = { { name = 'repairkit', price = 250 }, { name = 'advancedrepairkit', price = 750 } },
        mecano_bennys = { { name = 'repairkit', price = 250 }, { name = 'advancedrepairkit', price = 750 } },
    },

    -- Véhicules de service, par métier (grade = rang minimum pour le sortir).
    -- Un métier absent de cette liste n'a pas de garage de service.
    -- Les métiers à missions (taxi, routier, éboueur, dépannage) gardent aussi leur propre garage :
    -- leurs missions ne fonctionnent qu'avec les véhicules sortis de ce garage-là.
    vehicles = {
        police = {
            { model = 'police', label = 'Voiture de patrouille' },
            { model = 'police2', label = 'Voiture de patrouille (Buffalo)' },
            { model = 'police3', label = 'Voiture de patrouille (Interceptor)' },
            { model = 'policeb', label = 'Moto de police' },
            { model = 'police4', label = 'Voiture banalisée', grade = 2 },
            { model = 'policet', label = 'Fourgon de police', grade = 1 },
        },
        bcso = {
            { model = 'sheriff', label = 'Voiture du shérif' },
            { model = 'sheriff2', label = 'SUV du shérif' },
            { model = 'policeb', label = 'Moto' },
        },
        sasp = {
            { model = 'police', label = 'Voiture de patrouille' },
            { model = 'police3', label = 'Voiture de patrouille (Interceptor)' },
            { model = 'policeb', label = 'Moto' },
        },
        ambulance = {
            { model = 'ambulance', label = 'Ambulance' },
        },
        mecano_burton = {
            { model = 'towtruck', label = 'Dépanneuse' },
            { model = 'towtruck2', label = 'Petite dépanneuse' },
            { model = 'flatbed', label = 'Plateau' },
        },
        mecano_paleto = {
            { model = 'towtruck', label = 'Dépanneuse' },
            { model = 'towtruck2', label = 'Petite dépanneuse' },
            { model = 'flatbed', label = 'Plateau' },
        },
        mecano_bennys = {
            { model = 'towtruck', label = 'Dépanneuse' },
            { model = 'towtruck2', label = 'Petite dépanneuse' },
            { model = 'flatbed', label = 'Plateau' },
        },
        taxi = { { model = 'taxi', label = 'Taxi' } },
        trucker = { { model = 'mule', label = 'Camion' } },
        tow = {
            { model = 'towtruck', label = 'Dépanneuse' },
            { model = 'flatbed', label = 'Plateau' },
        },
        garbage = { { model = 'trash2', label = 'Camion-poubelle' } },
        livreur = { -- tournées de colis (aip_livraison) : le dépôt = les garages de service du métier
            { model = 'boxville2', label = 'Fourgon GoPostal' },
            { model = 'boxville4', label = 'Fourgon PostOP' },
        },
        realestate = { { model = 'tailgater', label = 'Voiture de fonction' } },
        cardealer = { { model = 'tailgater', label = 'Voiture de fonction' } },
        judge = { { model = 'schafter2', label = 'Voiture de fonction' } },
        lawyer = { { model = 'schafter2', label = 'Voiture de fonction' } },
    },

    -- Points de départ (avant tout changement fait en jeu avec /pointservice).
    --   service = prise de service   boss = gestion (patron)   stash = coffre
    --   shop = comptoir   garage = garage de service   wardrobe = vestiaire
    -- Dès qu'un métier est modifié en jeu, ses points sont enregistrés dans data/points.json
    -- et remplacent ceux d'ici.
    defaults = {
        police = { service = { vec3(440.085, -974.924, 30.689), vec3(-449.811, 6012.909, 31.815) } },
        bcso = { service = { vec3(440.085, -974.924, 30.689), vec3(-449.811, 6012.909, 31.815) } },
        sasp = { service = { vec3(440.085, -974.924, 30.689), vec3(-449.811, 6012.909, 31.815) } },
        ambulance = { service = { vec3(311.18, -599.25, 43.29), vec3(-254.88, 6324.5, 32.58) } },
        mecano_burton = { service = { vec3(-323.30, -128.79, 39.02) } },
    },
}
