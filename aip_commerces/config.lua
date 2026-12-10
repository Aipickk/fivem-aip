-- ============================================================================================
--  aip_commerces - Configuration
--  EN: Shops are created and placed in game with the admin command (see AdminCommand).
--  FR : Les commerces se créent et se placent en jeu avec la commande admin (voir AdminCommand).
-- ============================================================================================
return {
    -- EN: Language: 'fr' or 'en' (files in locales/) / FR : Langue : 'fr' ou 'en' (fichiers dans locales/)
    Locale = 'fr',

    -- EN: 'auto', 'qbx', 'qb' or 'esx' / FR : 'auto', 'qbx', 'qb' ou 'esx'
    Framework = 'auto',

    -- EN: 'auto', 'ox_target' or 'qb-target' / FR : 'auto', 'ox_target' ou 'qb-target'
    Target = 'auto',

    -- EN: Admin command and the ace group allowed to use it / FR : Commande admin et groupe ace autorisé
    AdminCommand = 'commerceadmin',
    AdminGroup = 'group.admin',

    -- EN: Radius of the interaction points (Alt) / FR : Rayon des points d'interaction (Alt)
    InteractRadius = 1.2,
    -- EN: Max distance checked by the server (anti-cheat) / FR : Distance maximale vérifiée par le serveur (anti-triche)
    MaxDistance = 5.0,

    -- EN: Shops one character can own / FR : Nombre de commerces qu'un personnage peut posséder
    MaxShopsPerPlayer = 1,
    -- EN: Employees per shop / FR : Employés par commerce
    MaxEmployees = 6,

    -- EN: Account used to buy a shop: 'bank' or 'cash' / FR : Compte utilisé pour acheter un commerce : 'bank' ou 'cash'
    PurchaseAccount = 'bank',
    -- EN: % of the shop price refunded when sold back to the state / FR : % du prix rendu en revendant à l'État
    SellBackPercent = 50,
    -- EN: Account that receives the money withdrawn from the till / FR : Compte qui reçoit l'argent retiré de la caisse
    WithdrawAccount = 'cash',

    -- EN: % taken by the state on each sale / FR : % prélevé par l'État sur chaque vente
    SaleTaxPercent = 5,
    -- EN: Payment methods accepted at the counter / FR : Moyens de paiement acceptés au comptoir
    PaymentMethods = { cash = true, bank = true },
    -- EN: Highest price an item can be sold for / FR : Prix maximum d'un article
    MaxItemPrice = 100000,

    -- EN: Max length of a shop name / FR : Longueur maximale du nom d'un commerce
    MaxNameLength = 30,

    -- EN: Stock of each shop (ox_inventory stash) / FR : Stock de chaque commerce (coffre ox_inventory)
    Stash = { slots = 50, weight = 500000 },

    -- EN: Number of lines shown in the history / FR : Nombre de lignes affichées dans l'historique
    HistorySize = 30,

    Blip = {
        enabled = true,
        showForSale = true, -- EN: also show shops for sale / FR : afficher aussi les commerces à vendre
        sprite = 52,
        scale = 0.7,
        colorOwned = 2,
        colorForSale = 0,
    },
}
