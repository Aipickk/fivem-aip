local config = require 'config'

local RESOURCE = GetCurrentResourceName()
local SAVE_FILE = 'data/points.json'
local OUTFITS_FILE = 'data/outfits.json'
local KINDS = { 'service', 'boss', 'stash', 'shop', 'garage', 'wardrobe' }
local IS_KIND = {}
for _, kind in ipairs(KINDS) do IS_KIND[kind] = true end

-- points[nomDuMetier][type] = { vec3 | vec4, ... }   (les garages gardent l'orientation : vec4)
local points = {}
-- outfits[nomDuMetier] = { { name, gender, grade, outfitData }, ... }
local outfits = {}
-- serviceVehicles[joueur] = netId de son véhicule de service
local serviceVehicles = {}

local function notify(target, key, kind, ...)
    TriggerClientEvent('ox_lib:notify', target, {
        title = locale('title'),
        description = locale(key, ...),
        type = kind or 'inform',
    })
end

local function xyz(p)
    return vec3(p.x, p.y, p.z)
end

local function toVectors(list)
    local out = {}
    if type(list) ~= 'table' then return out end
    for _, c in ipairs(list) do
        if type(c) ~= 'number' and c.x and c.y and c.z then
            out[#out + 1] = c.w and vec4(c.x, c.y, c.z, c.w) or vec3(c.x, c.y, c.z)
        end
    end
    return out
end

local function emptyEntry()
    local entry = {}
    for _, kind in ipairs(KINDS) do entry[kind] = {} end
    return entry
end

local function readJson(file)
    local raw = LoadResourceFile(RESOURCE, file)
    if not raw or raw == '' then return nil end
    local ok, data = pcall(json.decode, raw)
    if ok and type(data) == 'table' then return data end
    return nil
end

local function loadPoints()
    for job, entry in pairs(config.defaults) do
        points[job] = emptyEntry()
        for _, kind in ipairs(KINDS) do points[job][kind] = toVectors(entry[kind]) end
    end

    local saved = readJson(SAVE_FILE)
    if not saved then return end

    -- Un métier modifié en jeu remplace entièrement ses points de départ (y compris les suppressions)
    for job, entry in pairs(saved) do
        if type(entry) == 'table' then
            points[job] = emptyEntry()
            if entry[1] ~= nil then
                points[job].service = toVectors(entry) -- ancien format : simple liste de points de service
            else
                for _, kind in ipairs(KINDS) do points[job][kind] = toVectors(entry[kind]) end
            end
        end
    end
end

local function savePoints()
    local out = {}
    for job, entry in pairs(points) do
        out[job] = {}
        for _, kind in ipairs(KINDS) do
            out[job][kind] = {}
            for i, c in ipairs(entry[kind] or {}) do
                out[job][kind][i] = { x = c.x, y = c.y, z = c.z, w = c.w }
            end
        end
    end
    SaveResourceFile(RESOURCE, SAVE_FILE, json.encode(out, { indent = true }), -1)
end

local function saveOutfits()
    SaveResourceFile(RESOURCE, OUTFITS_FILE, json.encode(outfits, { indent = true }), -1)
end

loadPoints()
outfits = readJson(OUTFITS_FILE) or {}

local function getJob(name)
    return exports.qbx_core:GetJobs()[name]
end

local function playerJob(src)
    local player = exports.qbx_core:GetPlayer(src)
    return player and player.PlayerData.job
end

local function isAdmin(src)
    return IsPlayerAceAllowed(src, 'command.pointservice')
end

-- Prise de service : le joueur est-il à un point de service de son métier ? (appelé par qbx_core)
local function canTakeDuty(src)
    local job = playerJob(src)
    if not job then return false end

    local list = points[job.name] and points[job.name].service
    if not list or #list == 0 then return false end

    local coords = GetEntityCoords(GetPlayerPed(src))
    for i = 1, #list do
        if #(coords - xyz(list[i])) <= config.maxDutyDistance then return true end
    end
    return false
end

exports('CanTakeDuty', canTakeDuty)

-- Points d'un métier (copie), ex. exports.aip_service:GetPoints('livreur', 'garage')
exports('GetPoints', function(jobName, kind)
    local list = points[jobName] and points[jobName][kind] or {}
    local out = {}
    for i, c in ipairs(list) do out[i] = c end
    return out
end)

-- Coffres et comptoirs ------------------------------------------------------------------

local function registerInventories()
    local jobs = exports.qbx_core:GetJobs()
    for name, job in pairs(jobs) do
        if name ~= 'unemployed' then
            exports.ox_inventory:RegisterStash('aip_coffre_' .. name, locale('stash_label', job.label or name),
                config.stash.slots, config.stash.weight, false, { [name] = 0 })
        end
    end

    for name, items in pairs(config.shops) do
        local job = jobs[name]
        if job then
            local inventory = {}
            for i, entry in ipairs(items) do
                inventory[i] = { name = entry.name, price = entry.price }
            end
            exports.ox_inventory:RegisterShop('aip_fournitures_' .. name, {
                name = locale('shop_label', job.label or name),
                groups = { [name] = 0 },
                inventory = inventory,
            })
        end
    end
end

-- ox_inventory met quelques secondes à être prêt au démarrage : on réessaie jusqu'à ce qu'il le soit.
local function registerWhenInventoryReady()
    CreateThread(function()
        for _ = 1, 120 do
            if GetResourceState('ox_inventory') == 'started' and pcall(registerInventories) then
                return
            end
            Wait(500)
        end
        print('^1[aip_service] ox_inventory introuvable : coffres et comptoirs non créés.^0')
    end)
end

registerWhenInventoryReady()

AddEventHandler('onResourceStart', function(resource)
    if resource == 'ox_inventory' then registerWhenInventoryReady() end
end)

-- Véhicules de service ----------------------------------------------------------------------

local function vehicleDefinition(jobName, model)
    for _, v in ipairs(config.vehicles[jobName] or {}) do
        if v.model == model then return v end
    end
end

local function currentServiceVehicle(src)
    local netId = serviceVehicles[src]
    if not netId then return nil end
    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh ~= 0 and DoesEntityExist(veh) then return veh end
    serviceVehicles[src] = nil
end

RegisterNetEvent('aip_service:server:spawnVehicle', function(jobName, index, model)
    local src = source
    local job = playerJob(src)
    if not job or job.name ~= jobName then return end
    if config.requireDutyForStash and not job.onduty then return notify(src, 'not_on_duty', 'error') end

    local list = points[jobName] and points[jobName].garage
    local spot = list and list[tonumber(index) or 0]
    if not spot then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - xyz(spot)) > 20.0 then return notify(src, 'too_far', 'error') end

    local def = vehicleDefinition(jobName, model)
    local grade = job.grade and job.grade.level or 0
    if not def or (def.grade or 0) > grade then return end

    if currentServiceVehicle(src) then return notify(src, 'already_has_vehicle', 'error') end

    local ok, netId, veh = pcall(qbx.spawnVehicle, {
        model = model,
        spawnSource = vec4(spot.x, spot.y, spot.z, spot.w or 0.0),
        warp = GetPlayerPed(src),
        props = { plate = ('SERV%04d'):format(math.random(0, 9999)) },
    })
    if not ok or not netId or not veh then
        return notify(src, 'spawn_failed', 'error')
    end

    serviceVehicles[src] = netId
    Entity(veh).state:set('aipServiceJob', jobName, true)
    Entity(veh).state:set('fuel', 100.0, true)
    exports.qbx_vehiclekeys:GiveKeys(src, veh)
    notify(src, 'vehicle_out', 'success', def.label)
end)

RegisterNetEvent('aip_service:server:storeVehicle', function(netId)
    local src = source
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if veh == 0 or not DoesEntityExist(veh) then return end

    local jobName = Entity(veh).state.aipServiceJob
    local job = playerJob(src)
    if not jobName or not job or job.name ~= jobName then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > 10.0 then return notify(src, 'too_far', 'error') end

    local nearGarage = false
    for _, spot in ipairs((points[jobName] and points[jobName].garage) or {}) do
        if #(GetEntityCoords(veh) - xyz(spot)) <= config.garageStoreDistance then nearGarage = true break end
    end
    if not nearGarage then return notify(src, 'not_near_garage', 'error') end

    for seat = -1, 6 do
        if GetPedInVehicleSeat(veh, seat) ~= 0 then return notify(src, 'vehicle_occupied', 'error') end
    end

    DeleteEntity(veh)
    for player, id in pairs(serviceVehicles) do
        if id == tonumber(netId) then serviceVehicles[player] = nil end
    end
    notify(src, 'vehicle_stored', 'success')
end)

AddEventHandler('playerDropped', function()
    local veh = currentServiceVehicle(source)
    if veh then DeleteEntity(veh) end
    serviceVehicles[source] = nil
end)

-- Vestiaires : tenues créées en jeu par les admins -------------------------------------------

lib.callback.register('aip_service:getOutfits', function(source, gender)
    local job = playerJob(source)
    if not job then return {} end
    local grade = job.grade and job.grade.level or 0
    local list = {}
    for _, o in ipairs(outfits[job.name] or {}) do
        if o.gender == gender and (o.grade or 0) <= grade then
            list[#list + 1] = { name = o.name, outfitData = o.outfitData, jobName = job.name, gender = gender }
        end
    end
    return list
end)

lib.callback.register('aip_service:getJobOutfits', function(source, jobName)
    if not isAdmin(source) then return nil end
    return outfits[jobName] or {}
end)

RegisterNetEvent('aip_service:server:saveOutfit', function(jobName, data)
    local src = source
    if not isAdmin(src) or not getJob(jobName) or type(data) ~= 'table' then return end
    if type(data.name) ~= 'string' or data.name == '' or type(data.outfitData) ~= 'table' then return end
    if data.gender ~= 'Male' and data.gender ~= 'Female' then return end

    outfits[jobName] = outfits[jobName] or {}
    outfits[jobName][#outfits[jobName] + 1] = {
        name = data.name:sub(1, 40),
        gender = data.gender,
        grade = math.max(0, math.floor(tonumber(data.grade) or 0)),
        outfitData = data.outfitData,
    }
    saveOutfits()
    notify(src, 'outfit_saved', 'success', data.name)
end)

RegisterNetEvent('aip_service:server:deleteOutfit', function(jobName, index)
    local src = source
    index = tonumber(index)
    if not isAdmin(src) or not outfits[jobName] or not index or not outfits[jobName][index] then return end
    table.remove(outfits[jobName], index)
    saveOutfits()
    notify(src, 'outfit_deleted', 'success')
end)

-- Échanges avec les joueurs ---------------------------------------------------------------

lib.callback.register('aip_service:getPoints', function()
    return points
end)

local function broadcast()
    TriggerClientEvent('aip_service:client:refresh', -1, points)
end

local function jobList()
    local list = {}
    for name, job in pairs(exports.qbx_core:GetJobs()) do
        if name ~= 'unemployed' then
            local entry = points[name] or emptyEntry()
            local item = {
                name = name,
                label = job.label or name,
                hasShop = config.shops[name] ~= nil,
                hasGarage = config.vehicles[name] ~= nil,
                outfits = outfits[name] and #outfits[name] or 0,
                grades = {},
            }
            for _, kind in ipairs(KINDS) do item[kind] = #(entry[kind] or {}) end
            for level, grade in pairs(job.grades or {}) do
                item.grades[#item.grades + 1] = { value = tostring(level), label = ('%s - %s'):format(level, grade.name or '') }
            end
            table.sort(item.grades, function(a, b) return tonumber(a.value) < tonumber(b.value) end)
            list[#list + 1] = item
        end
    end
    table.sort(list, function(a, b) return a.label < b.label end)
    return list
end

lib.addCommand('pointservice', {
    help = locale('cmd_help'),
    params = {
        { name = 'metier', type = 'string', help = locale('cmd_param_help'), optional = true },
    },
    restricted = 'group.admin',
}, function(source, args)
    local job = args.metier
    if job and not getJob(job) then
        return notify(source, 'unknown_job', 'error', job)
    end
    TriggerClientEvent('aip_service:client:adminMenu', source, jobList(), job)
end)

lib.callback.register('aip_service:getJobList', function(source)
    if not isAdmin(source) then return nil end
    return jobList()
end)

-- Seuls les admins (group.admin) peuvent ajouter ou supprimer des points
RegisterNetEvent('aip_service:server:addPoint', function(jobName, kind, coords)
    local src = source
    if not isAdmin(src) or not IS_KIND[kind] then return end
    if type(jobName) ~= 'string' or not getJob(jobName) then return end
    if kind == 'shop' and not config.shops[jobName] then return end
    if kind == 'garage' and not config.vehicles[jobName] then return end

    local coordsType = type(coords)
    if coordsType ~= 'vector3' and coordsType ~= 'vector4' then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - xyz(coords)) > 10.0 then return end
    if kind ~= 'garage' then coords = xyz(coords) end

    points[jobName] = points[jobName] or emptyEntry()
    points[jobName][kind] = points[jobName][kind] or {}
    points[jobName][kind][#points[jobName][kind] + 1] = coords
    savePoints()
    broadcast()
    notify(src, kind .. '_added', 'success', getJob(jobName).label or jobName)
end)

RegisterNetEvent('aip_service:server:removePoint', function(jobName, kind, index)
    local src = source
    if not isAdmin(src) or not IS_KIND[kind] then return end
    index = tonumber(index)
    local list = type(jobName) == 'string' and points[jobName] and points[jobName][kind]
    if not list or not index or not list[index] then return end

    table.remove(list, index)
    savePoints()
    broadcast()
    notify(src, 'point_removed', 'success')
end)
