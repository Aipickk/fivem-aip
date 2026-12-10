local config = require 'config'

local RESOURCE = GetCurrentResourceName()
local SAVE_FILE = 'data/adresses.json'
local PILES_FILE = 'data/piles.json'

local addresses = {}
-- piles de colis du dépôt (vec4 : position + orientation), placées par l'admin
local piles = {}
-- rounds[joueur] = { stops = { vec3, ... }, loaded, current, carrying, van (netId), depot (vec3), earned }
-- loaded < #stops : phase de chargement (colis à porter de la pile au fourgon)
local rounds = {}

local function notify(target, key, kind, ...)
    TriggerClientEvent('ox_lib:notify', target, {
        title = locale('title'),
        description = locale(key, ...),
        type = kind or 'inform',
    })
end

-- Adresses -------------------------------------------------------------------------------

local function loadAddresses()
    local raw = LoadResourceFile(RESOURCE, SAVE_FILE)
    if raw and raw ~= '' then
        local ok, data = pcall(json.decode, raw)
        if ok and type(data) == 'table' then
            addresses = {}
            for _, c in ipairs(data) do
                if c.x and c.y and c.z then addresses[#addresses + 1] = vec3(c.x, c.y, c.z) end
            end
            return
        end
    end
    addresses = {}
    for i, c in ipairs(config.addresses) do addresses[i] = c end
end

local function saveAddresses()
    local out = {}
    for i, c in ipairs(addresses) do out[i] = { x = c.x, y = c.y, z = c.z } end
    SaveResourceFile(RESOURCE, SAVE_FILE, json.encode(out, { indent = true }), -1)
end

loadAddresses()

local function loadPiles()
    piles = {}
    local raw = LoadResourceFile(RESOURCE, PILES_FILE)
    if not raw or raw == '' then return end
    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then return end
    for _, c in ipairs(data) do
        if c.x and c.y and c.z then piles[#piles + 1] = vec4(c.x, c.y, c.z, c.w or 0.0) end
    end
end

local function savePiles()
    local out = {}
    for i, c in ipairs(piles) do out[i] = { x = c.x, y = c.y, z = c.z, w = c.w } end
    SaveResourceFile(RESOURCE, PILES_FILE, json.encode(out, { indent = true }), -1)
end

loadPiles()

lib.callback.register('aip_livraison:server:getPiles', function()
    return piles
end)

-- Outils -----------------------------------------------------------------------------------

local function getPlayer(src)
    return exports.qbx_core:GetPlayer(src)
end

local function isWorking(src)
    local player = getPlayer(src)
    local job = player and player.PlayerData.job
    return job and job.name == config.job and job.onduty, player
end

local function playerCoords(src)
    return GetEntityCoords(GetPlayerPed(src))
end

local function nearestDepot(coords)
    local best, bestDist
    for _, spot in ipairs(exports.aip_service:GetPoints(config.job, 'garage')) do
        local p = vec3(spot.x, spot.y, spot.z)
        local d = #(coords - p)
        if not bestDist or d < bestDist then best, bestDist = p, d end
    end
    return best, bestDist
end

local function vanEntity(netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if veh == 0 or not DoesEntityExist(veh) then return nil end
    if Entity(veh).state.aipServiceJob ~= config.job then return nil end
    return veh
end

-- Choisit les arrêts : au hasard parmi les adresses proches du dépôt, puis dans l'ordre le plus court
local function buildStops(depot)
    local near, all = {}, {}
    for _, c in ipairs(addresses) do
        all[#all + 1] = c
        if #(c - depot) <= config.maxAddressDistance then near[#near + 1] = c end
    end

    local pool = near
    if #pool < config.parcelsPerRound then
        table.sort(all, function(a, b) return #(a - depot) < #(b - depot) end)
        pool = {}
        for i = 1, math.min(config.parcelsPerRound, #all) do pool[i] = all[i] end
    end

    -- mélange
    for i = #pool, 2, -1 do
        local j = math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end

    local chosen = {}
    for i = 1, math.min(config.parcelsPerRound, #pool) do chosen[i] = pool[i] end

    -- ordre : toujours l'arrêt restant le plus proche
    local stops, from = {}, depot
    while #chosen > 0 do
        local bestIndex, bestDist = 1, math.huge
        for i, c in ipairs(chosen) do
            local d = #(c - from)
            if d < bestDist then bestIndex, bestDist = i, d end
        end
        from = table.remove(chosen, bestIndex)
        stops[#stops + 1] = from
    end
    return stops
end

local function clientRound(round)
    if not round then return nil end
    return {
        stops = round.stops,
        loaded = round.loaded,
        current = round.current,
        carrying = round.carrying,
        van = round.van,
        earned = round.earned,
    }
end

-- Tournée ----------------------------------------------------------------------------------

lib.callback.register('aip_livraison:server:canLoad', function(source, netId)
    local working = isWorking(source)
    if not working then notify(source, 'not_on_duty', 'error') return false end
    if rounds[source] then notify(source, 'already_on_round', 'error') return false end

    local coords = playerCoords(source)
    local depot, dist = nearestDepot(coords)
    if not depot then notify(source, 'no_depot', 'error') return false end
    if dist > config.depotDistance then notify(source, 'not_at_depot', 'error') return false end

    local veh = vanEntity(netId)
    if not veh or #(coords - GetEntityCoords(veh)) > config.vanDistance then
        notify(source, 'no_van', 'error')
        return false
    end
    if #addresses == 0 then notify(source, 'no_addresses', 'error') return false end
    if #piles == 0 then notify(source, 'no_pile', 'error') return false end
    return true
end)

lib.callback.register('aip_livraison:server:start', function(source, netId)
    local working = isWorking(source)
    if not working or rounds[source] then return nil end

    local coords = playerCoords(source)
    local depot, dist = nearestDepot(coords)
    local veh = vanEntity(netId)
    if not depot or dist > config.depotDistance + 10.0 then return nil end
    if not veh or #(coords - GetEntityCoords(veh)) > config.vanDistance + 10.0 then return nil end

    local stops = buildStops(depot)
    if #stops == 0 then return nil end

    rounds[source] = {
        stops = stops,
        loaded = 0,
        current = 1,
        carrying = false,
        van = tonumber(netId),
        depot = depot,
        earned = 0,
    }
    notify(source, 'round_to_load', 'inform', #stops)
    return clientRound(rounds[source])
end)

lib.callback.register('aip_livraison:server:takeParcel', function(source)
    local round = rounds[source]
    if not round or round.carrying or round.loaded < #round.stops then return false end
    if not isWorking(source) then notify(source, 'not_on_duty', 'error') return false end

    local veh = vanEntity(round.van)
    if not veh then
        notify(source, 'van_lost', 'error')
        rounds[source] = nil
        return 'van_lost'
    end
    if #(playerCoords(source) - GetEntityCoords(veh)) > 8.0 then notify(source, 'too_far', 'error') return false end

    round.carrying = true
    return true
end)

lib.callback.register('aip_livraison:server:putBack', function(source)
    local round = rounds[source]
    if not round or not round.carrying or round.loaded < #round.stops then return false end
    local veh = vanEntity(round.van)
    if not veh or #(playerCoords(source) - GetEntityCoords(veh)) > 8.0 then return false end
    round.carrying = false
    return true
end)

-- Chargement : prendre un colis sur une pile du dépôt, puis le ranger dans le fourgon
lib.callback.register('aip_livraison:server:takeFromPile', function(source)
    local round = rounds[source]
    if not round or round.carrying or round.loaded >= #round.stops then return false end
    if not isWorking(source) then notify(source, 'not_on_duty', 'error') return false end

    local coords = playerCoords(source)
    local near = false
    for _, c in ipairs(piles) do
        if #(coords - vec3(c.x, c.y, c.z)) <= 4.0 then near = true break end
    end
    if not near then notify(source, 'too_far', 'error') return false end

    round.carrying = true
    return true
end)

lib.callback.register('aip_livraison:server:loadParcel', function(source)
    local round = rounds[source]
    if not round or not round.carrying or round.loaded >= #round.stops then return nil end
    if not isWorking(source) then notify(source, 'not_on_duty', 'error') return nil end

    local veh = vanEntity(round.van)
    if not veh then
        notify(source, 'van_lost', 'error')
        rounds[source] = nil
        return 'van_lost'
    end
    if #(playerCoords(source) - GetEntityCoords(veh)) > 8.0 then notify(source, 'too_far', 'error') return nil end

    round.carrying = false
    round.loaded = round.loaded + 1
    if round.loaded >= #round.stops then
        notify(source, 'round_loaded', 'success', #round.stops)
    else
        notify(source, 'parcel_loaded', 'inform', round.loaded, #round.stops)
    end
    return clientRound(round)
end)

-- Le colis porté est perdu de vue (script relancé) : il retourne à sa place
lib.callback.register('aip_livraison:server:resetCarry', function(source)
    if rounds[source] then rounds[source].carrying = false end
    return true
end)

lib.callback.register('aip_livraison:server:deliver', function(source)
    local round = rounds[source]
    if not round or not round.carrying or round.loaded < #round.stops then return nil end
    local working, player = isWorking(source)
    if not working then notify(source, 'not_on_duty', 'error') return nil end

    local stop = round.stops[round.current]
    if not stop or #(playerCoords(source) - stop) > 5.0 then
        notify(source, 'too_far', 'error')
        return nil
    end

    local from = round.current == 1 and round.depot or round.stops[round.current - 1]
    local amount = math.floor(config.pay.base + #(stop - from) * config.pay.perMeter + 0.5)

    round.carrying = false
    round.current = round.current + 1
    local finished = round.current > #round.stops
    if finished then amount = amount + config.pay.roundBonus end

    player.Functions.AddMoney(config.pay.account, amount, 'livraison-colis')
    round.earned = round.earned + amount

    if finished then
        notify(source, 'round_finished', 'success', amount, round.earned)
        rounds[source] = nil
        return { finished = true }
    end

    notify(source, 'parcel_delivered', 'success', amount, #round.stops - round.current + 1)
    return { finished = false, round = clientRound(round) }
end)

lib.callback.register('aip_livraison:server:cancel', function(source)
    if not rounds[source] then return false end
    rounds[source] = nil
    return true
end)

lib.callback.register('aip_livraison:server:getRound', function(source)
    return clientRound(rounds[source])
end)

AddEventHandler('playerDropped', function()
    rounds[source] = nil
end)

-- Adresses : réservé aux admins ------------------------------------------------------------------

local function isAdmin(src)
    return IsPlayerAceAllowed(src, 'command.adresselivraison')
end

lib.addCommand('adresselivraison', {
    help = locale('cmd_help'),
    restricted = 'group.admin',
}, function(source)
    TriggerClientEvent('aip_livraison:client:adminMenu', source, addresses, piles)
end)

RegisterNetEvent('aip_livraison:server:addAddress', function(coords)
    local src = source
    if not isAdmin(src) or type(coords) ~= 'vector3' then return end
    if #(playerCoords(src) - coords) > 10.0 then return end
    addresses[#addresses + 1] = coords
    saveAddresses()
    notify(src, 'address_added', 'success', #addresses)
    TriggerClientEvent('aip_livraison:client:adminMenu', src, addresses, piles)
end)

RegisterNetEvent('aip_livraison:server:removeAddress', function(index)
    local src = source
    index = tonumber(index)
    if not isAdmin(src) or not index or not addresses[index] then return end
    table.remove(addresses, index)
    saveAddresses()
    notify(src, 'address_removed', 'success')
    TriggerClientEvent('aip_livraison:client:adminMenu', src, addresses, piles)
end)

RegisterNetEvent('aip_livraison:server:addPile', function(coords)
    local src = source
    if not isAdmin(src) or type(coords) ~= 'vector4' then return end
    if #(playerCoords(src) - vec3(coords.x, coords.y, coords.z)) > 10.0 then return end
    piles[#piles + 1] = coords
    savePiles()
    TriggerClientEvent('aip_livraison:client:piles', -1, piles)
    notify(src, 'pile_added', 'success', #piles)
    TriggerClientEvent('aip_livraison:client:adminMenu', src, addresses, piles)
end)

RegisterNetEvent('aip_livraison:server:removePile', function(index)
    local src = source
    index = tonumber(index)
    if not isAdmin(src) or not index or not piles[index] then return end
    table.remove(piles, index)
    savePiles()
    TriggerClientEvent('aip_livraison:client:piles', -1, piles)
    notify(src, 'pile_removed', 'success')
    TriggerClientEvent('aip_livraison:client:adminMenu', src, addresses, piles)
end)
