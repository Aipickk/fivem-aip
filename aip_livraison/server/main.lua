-- ============================================================================================
--  aip_livraison - Serveur / Server
-- ============================================================================================
local PILES_FILE, ADDRESSES_FILE = 'data/piles.json', 'data/addresses.json'

Piles, Addresses = {}, {} -- EN: shared with server/admin.lua / FR : partagés avec server/admin.lua

local rounds = {}    -- [src] = { stops, loaded, current, carrying, depot, depotId, earned }
local vans = {}      -- [src] = { netId, deposit }
local lastRound = {} -- [identifier] = os.time() of the last round end
local earnings = {}  -- [identifier] = { { t, a }, ... } for the hourly cap

local function notify(src, key, kind, ...)
    Bridge.notify(src, locale(key, ...), kind)
end

local function pcoords(src) return GetEntityCoords(GetPlayerPed(src)) end
local function v3(c) return vec3(c.x, c.y, c.z) end

function DepotById(id)
    for _, d in ipairs(Config.Depots) do
        if d.id == id then return d end
    end
end

-- EN: Depot whose area contains the coords / FR : Dépôt dont la zone contient la position
function DepotAt(coords)
    local best, bestDist
    for _, d in ipairs(Config.Depots) do
        local dist = #(coords - v3(d.coords))
        if dist <= d.radius and (not bestDist or dist < bestDist) then best, bestDist = d, dist end
    end
    return best
end

-- Données / Data ----------------------------------------------------------------------------
local function readJson(file)
    local raw = LoadResourceFile(RES, file)
    if not raw or raw:gsub('%s', '') == '' then return nil end
    local ok, data = pcall(json.decode, raw)
    return ok and type(data) == 'table' and data or nil
end

function LoadPiles()
    Piles = {}
    local data = readJson(PILES_FILE)
    if data then
        for _, c in ipairs(data) do
            if c.x and c.y and c.z then
                local depot = (c.depot and DepotById(c.depot)) or DepotAt(vec3(c.x, c.y, c.z))
                if depot then Piles[#Piles + 1] = { coords = vec4(c.x, c.y, c.z, c.w or 0.0), depot = depot.id } end
            end
        end
        return
    end
    for _, d in ipairs(Config.Depots) do
        for _, c in ipairs(d.piles or {}) do Piles[#Piles + 1] = { coords = c, depot = d.id } end
    end
end

function SavePiles()
    local out = {}
    for i, p in ipairs(Piles) do
        out[i] = { x = p.coords.x, y = p.coords.y, z = p.coords.z, w = p.coords.w, depot = p.depot }
    end
    SaveResourceFile(RES, PILES_FILE, json.encode(out, { indent = true }), -1)
end

function ResetPiles()
    SaveResourceFile(RES, PILES_FILE, '', -1)
    LoadPiles()
end

function LoadAddresses()
    Addresses = {}
    local data = readJson(ADDRESSES_FILE)
    if data then
        for _, c in ipairs(data) do
            if c.x and c.y and c.z then Addresses[#Addresses + 1] = vec3(c.x, c.y, c.z) end
        end
        return
    end
    for i, c in ipairs(Config.Addresses) do Addresses[i] = c end
end

function SaveAddresses()
    local out = {}
    for i, c in ipairs(Addresses) do out[i] = { x = c.x, y = c.y, z = c.z } end
    SaveResourceFile(RES, ADDRESSES_FILE, json.encode(out, { indent = true }), -1)
end

function ResetAddresses()
    SaveResourceFile(RES, ADDRESSES_FILE, '', -1)
    LoadAddresses()
end

function BroadcastPiles()
    TriggerClientEvent('aip_livraison:client:piles', -1, Piles)
end

LoadPiles()
LoadAddresses()

lib.callback.register('aip_livraison:getPiles', function() return Piles end)

CreateThread(function()
    if Config.Job.required and Config.Job.create then
        Wait(1000)
        Bridge.ensureJob(Config.Job)
    end
end)

-- Métier / Job ------------------------------------------------------------------------------
local function jobState(src)
    if not Config.Job.required then return true end
    local job = Bridge.getJob(src)
    if not job or job.name ~= Config.Job.name then return false, 'not_job' end
    if Config.Job.requireDuty and Bridge.hasDuty and not job.onDuty then return false, 'not_on_duty' end
    return true, nil, job
end

local function canWork(src)
    local ok, reason = jobState(src)
    if not ok then notify(src, reason, 'error') end
    return ok
end

-- EN: Depot whose clerk is next to the player / FR : Dépôt dont l'employé est à côté du joueur
local function clerkDepot(src)
    local coords = pcoords(src)
    for _, d in ipairs(Config.Depots) do
        local c = d.clerk and d.clerk.coords
        if c and #(coords - v3(c)) <= Config.Distances.target + 3.0 then return d end
    end
end

local function vanEntity(src)
    local v = vans[src]
    if not v then return nil end
    local veh = NetworkGetEntityFromNetworkId(v.netId)
    if veh == 0 or not DoesEntityExist(veh) then return nil end
    return veh
end

local function clientRound(src)
    local r = rounds[src]
    if not r then return nil end
    return { stops = r.stops, loaded = r.loaded, current = r.current, carrying = r.carrying, earned = r.earned }
end

local function endRound(src)
    rounds[src] = nil
    local ident = Bridge.getIdentifier(src)
    if ident and (Config.Round.cooldown or 0) > 0 then lastRound[ident] = os.time() end
end

lib.callback.register('aip_livraison:getState', function(src)
    return { round = clientRound(src), van = vanEntity(src) and vans[src].netId or nil }
end)

lib.callback.register('aip_livraison:setDuty', function(src, state)
    if not Config.Job.required or not Config.Job.dutyAtDepot or not Bridge.hasDuty then return false end
    local job = Bridge.getJob(src)
    if not job or job.name ~= Config.Job.name then notify(src, 'not_job', 'error') return false end
    if not clerkDepot(src) then notify(src, 'too_far', 'error') return false end
    state = state == true
    Bridge.setDuty(src, state)
    if not state and rounds[src] then endRound(src) end
    notify(src, state and 'duty_on' or 'duty_off', 'success')
    return true
end)

-- Fourgon / Van -----------------------------------------------------------------------------
local function freeSpawn(depot)
    local vehicles = GetAllVehicles()
    for _, s in ipairs(depot.vanSpawns or {}) do
        local free = true
        for _, veh in ipairs(vehicles) do
            if #(GetEntityCoords(veh) - v3(s)) < 3.0 then free = false break end
        end
        if free then return s end
    end
end

local function randomPlate()
    local plate = (Config.Van.platePrefix or ''):upper():sub(1, 8)
    while #plate < 8 do plate = plate .. math.random(0, 9) end
    return plate
end

lib.callback.register('aip_livraison:spawnVan', function(src, index)
    if not canWork(src) then return nil end
    local depot = clerkDepot(src)
    if not depot then notify(src, 'too_far', 'error') return nil end
    local data = Config.Van.models[tonumber(index) or 0]
    if not data then return nil end
    if vanEntity(src) then notify(src, 'van_already', 'error') return nil end
    vans[src] = nil

    local spot = freeSpawn(depot)
    if not spot then notify(src, 'spawn_blocked', 'error') return nil end

    local deposit = Config.Van.deposit or 0
    if deposit > 0 and not Bridge.removeMoney(src, Config.Van.depositAccount, deposit, 'aip_livraison') then
        notify(src, 'no_money_deposit', 'error', FormatMoney(deposit))
        return nil
    end

    local veh = CreateVehicleServerSetter(joaat(data.model), 'automobile', spot.x, spot.y, spot.z, spot.w)
    local timeout = GetGameTimer() + 3000
    while (not veh or veh == 0 or not DoesEntityExist(veh)) and GetGameTimer() < timeout do Wait(50) end
    if not veh or veh == 0 or not DoesEntityExist(veh) then
        if deposit > 0 then Bridge.addMoney(src, Config.Van.depositAccount, deposit, 'aip_livraison') end
        notify(src, 'spawn_failed', 'error')
        return nil
    end

    local plate = randomPlate()
    SetVehicleNumberPlateText(veh, plate)
    local state = Entity(veh).state
    state:set('aipLivraison', src, true)
    state:set('fuel', 100.0, true) -- ox_fuel
    local netId = NetworkGetNetworkIdFromEntity(veh)
    vans[src] = { netId = netId, deposit = deposit }
    Bridge.giveKeys(src, veh, plate)
    if Config.Van.warpIntoVan then TaskWarpPedIntoVehicle(GetPlayerPed(src), veh, -1) end

    if deposit > 0 then notify(src, 'van_ready_deposit', 'success', FormatMoney(deposit))
    else notify(src, 'van_ready', 'success') end
    return netId
end)

lib.callback.register('aip_livraison:storeVan', function(src)
    local v, veh = vans[src], vanEntity(src)
    if not v or not veh then
        vans[src] = nil
        notify(src, 'no_van', 'error')
        return false
    end
    local vehCoords = GetEntityCoords(veh)
    if not DepotAt(vehCoords) then notify(src, 'store_at_depot', 'error') return false end
    if #(pcoords(src) - vehCoords) > Config.Distances.van then notify(src, 'too_far', 'error') return false end
    if rounds[src] then endRound(src) end
    DeleteEntity(veh)
    vans[src] = nil
    if v.deposit > 0 then
        Bridge.addMoney(src, Config.Van.depositAccount, v.deposit, 'aip_livraison')
        notify(src, 'deposit_back', 'success', FormatMoney(v.deposit))
    else
        notify(src, 'van_stored', 'success')
    end
    return true
end)

-- Tournée / Round ---------------------------------------------------------------------------
-- EN: Random addresses near the depot, then the shortest order / FR : Adresses au hasard près du dépôt, puis l'ordre le plus court
local function buildStops(depot)
    local wanted = Config.Round.parcels
    local near, all = {}, {}
    for _, c in ipairs(Addresses) do
        all[#all + 1] = c
        if #(c - depot) <= Config.Round.maxAddressDistance then near[#near + 1] = c end
    end
    local pool = near
    if #pool < wanted then
        table.sort(all, function(a, b) return #(a - depot) < #(b - depot) end)
        pool = {}
        for i = 1, math.min(wanted, #all) do pool[i] = all[i] end
    end
    for i = #pool, 2, -1 do
        local j = math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end
    local chosen = {}
    for i = 1, math.min(wanted, #pool) do chosen[i] = pool[i] end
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

lib.callback.register('aip_livraison:startRound', function(src)
    if not canWork(src) then return nil end
    if rounds[src] then notify(src, 'already_on_round', 'error') return nil end

    local ident = Bridge.getIdentifier(src)
    local cooldown = Config.Round.cooldown or 0
    if cooldown > 0 and ident and lastRound[ident] then
        local left = lastRound[ident] + cooldown - os.time()
        if left > 0 then notify(src, 'cooldown', 'error', left) return nil end
    end

    local coords = pcoords(src)
    local depot = DepotAt(coords)
    if not depot then notify(src, 'not_at_depot', 'error') return nil end
    local veh = vanEntity(src)
    if not veh then notify(src, 'no_van', 'error') return nil end
    if #(coords - GetEntityCoords(veh)) > Config.Distances.van then notify(src, 'van_too_far', 'error') return nil end
    if #Addresses == 0 then notify(src, 'no_addresses', 'error') return nil end

    local hasPile = false
    for _, p in ipairs(Piles) do
        if p.depot == depot.id then hasPile = true break end
    end
    if not hasPile then notify(src, 'no_pile', 'error') return nil end

    local stops = buildStops(v3(depot.coords))
    if #stops == 0 then notify(src, 'no_addresses', 'error') return nil end

    rounds[src] = { stops = stops, loaded = 0, current = 1, carrying = false, depot = v3(depot.coords), depotId = depot.id, earned = 0 }
    notify(src, 'round_to_load', 'inform', #stops)
    return clientRound(src)
end)

-- EN: Checks the van of the round; cancels the round if it is gone / FR : Vérifie le fourgon ; annule la tournée s'il a disparu
local function roundVan(src)
    local veh = vanEntity(src)
    if not veh then
        notify(src, 'van_lost', 'error')
        rounds[src] = nil
        return nil, 'van_lost'
    end
    return veh
end

local function nearVanRear(src, veh)
    if #(pcoords(src) - GetEntityCoords(veh)) > Config.Distances.vanRear then
        notify(src, 'too_far', 'error')
        return false
    end
    return true
end

lib.callback.register('aip_livraison:takeFromPile', function(src)
    local round = rounds[src]
    if not round or round.carrying or round.loaded >= #round.stops then return false end
    if not canWork(src) then return false end
    local coords = pcoords(src)
    for _, p in ipairs(Piles) do
        if p.depot == round.depotId and #(coords - v3(p.coords)) <= Config.Distances.pile then
            round.carrying = true
            return true
        end
    end
    notify(src, 'too_far', 'error')
    return false
end)

lib.callback.register('aip_livraison:loadParcel', function(src)
    local round = rounds[src]
    if not round or not round.carrying or round.loaded >= #round.stops then return nil end
    if not canWork(src) then return nil end
    local veh, lost = roundVan(src)
    if not veh then return lost end
    if not nearVanRear(src, veh) then return nil end
    round.carrying = false
    round.loaded = round.loaded + 1
    if round.loaded >= #round.stops then notify(src, 'round_loaded', 'success', #round.stops)
    else notify(src, 'parcel_loaded', 'inform', round.loaded, #round.stops) end
    return clientRound(src)
end)

lib.callback.register('aip_livraison:takeParcel', function(src)
    local round = rounds[src]
    if not round or round.carrying or round.loaded < #round.stops then return false end
    if not canWork(src) then return false end
    local veh, lost = roundVan(src)
    if not veh then return lost end
    if not nearVanRear(src, veh) then return false end
    round.carrying = true
    return true
end)

lib.callback.register('aip_livraison:putBack', function(src)
    local round = rounds[src]
    if not round or not round.carrying or round.loaded < #round.stops then return false end
    local veh = vanEntity(src)
    if not veh or #(pcoords(src) - GetEntityCoords(veh)) > Config.Distances.vanRear then return false end
    round.carrying = false
    return true
end)

lib.callback.register('aip_livraison:resetCarry', function(src)
    if rounds[src] then rounds[src].carrying = false end
    return true
end)

-- EN: Grade bonus and hourly cap / FR : Bonus de rang et plafond par heure
local function finalPay(src, amount)
    if Config.Job.required then
        local job = Bridge.getJob(src)
        local pct = job and Config.Pay.gradeBonus and Config.Pay.gradeBonus[job.grade] or 0
        amount = amount + amount * pct / 100
    end
    amount = math.floor(amount + 0.5)
    local max = Config.Pay.maxPerHour or 0
    local ident = Bridge.getIdentifier(src)
    if max > 0 and ident then
        local now, total, list = os.time(), 0, {}
        for _, e in ipairs(earnings[ident] or {}) do
            if now - e.t < 3600 then
                list[#list + 1] = e
                total = total + e.a
            end
        end
        if total + amount > max then
            amount = math.max(0, max - total)
            notify(src, 'pay_capped', 'error', FormatMoney(max))
        end
        if amount > 0 then list[#list + 1] = { t = now, a = amount } end
        earnings[ident] = list
    end
    return amount
end

lib.callback.register('aip_livraison:deliver', function(src)
    local round = rounds[src]
    if not round or not round.carrying or round.loaded < #round.stops then return nil end
    if not canWork(src) then return nil end
    local stop = round.stops[round.current]
    if not stop or #(pcoords(src) - stop) > Config.Distances.door then
        notify(src, 'too_far', 'error')
        return nil
    end

    local from = round.current == 1 and round.depot or round.stops[round.current - 1]
    local amount = Config.Pay.base + #(stop - from) * Config.Pay.perMeter
    round.carrying = false
    round.current = round.current + 1
    local finished = round.current > #round.stops
    if finished then amount = amount + Config.Pay.roundBonus end

    amount = finalPay(src, amount)
    if amount > 0 then Bridge.addMoney(src, Config.Pay.account, amount, 'aip_livraison') end
    round.earned = round.earned + amount

    if finished then
        notify(src, 'round_finished', 'success', FormatMoney(amount), FormatMoney(round.earned))
        endRound(src)
        return { finished = true }
    end
    notify(src, 'parcel_delivered', 'success', FormatMoney(amount), #round.stops - round.current + 1)
    return { finished = false, round = clientRound(src) }
end)

lib.callback.register('aip_livraison:cancel', function(src)
    if not rounds[src] then return false end
    endRound(src)
    return true
end)

-- Nettoyage / Cleanup -----------------------------------------------------------------------
AddEventHandler('playerDropped', function()
    local src = source
    rounds[src] = nil
    local veh = vanEntity(src)
    if veh then DeleteEntity(veh) end
    vans[src] = nil
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    for src in pairs(vans) do
        local veh = vanEntity(src)
        if veh then DeleteEntity(veh) end
    end
end)
