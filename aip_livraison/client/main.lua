local config = require 'config'

local round = nil        -- tournée en cours (envoyée par le serveur)
local stopBlip = nil     -- blip de l'adresse à livrer
local stopZone = nil     -- zone Alt (ox_target) à la porte
local parcelProp = nil   -- colis dans les bras
local depotBlips = {}
local pileObjects = {}   -- piles de colis du dépôt (objets posés au sol)
local pileZones = {}
local busy = false

local function notify(key, kind, ...)
    lib.notify({ title = locale('title'), description = locale(key, ...), type = kind or 'inform' })
end

local function job()
    return QBX.PlayerData and QBX.PlayerData.job
end

local function isLoading()
    return round ~= nil and round.loaded < #round.stops
end

local function isLivreur()
    local j = job()
    return j and j.name == config.job
end

local function streetName(c)
    local hash = GetStreetNameAtCoord(c.x, c.y, c.z)
    local name = GetStreetNameFromHashKey(hash)
    if not name or name == '' then return locale('unknown_street') end
    return name
end

-- Colis dans les bras -------------------------------------------------------------------------

local function stopCarrying()
    if parcelProp and DoesEntityExist(parcelProp) then DeleteEntity(parcelProp) end
    parcelProp = nil
    StopAnimTask(cache.ped, config.parcel.dict, config.parcel.anim, 1.0)
end

local function startCarrying()
    stopCarrying()
    local p = config.parcel
    lib.requestAnimDict(p.dict)
    lib.requestModel(p.model)
    local coords = GetEntityCoords(cache.ped)
    parcelProp = CreateObject(joaat(p.model), coords.x, coords.y, coords.z + 0.2, true, true, false)
    SetModelAsNoLongerNeeded(joaat(p.model))
    AttachEntityToEntity(parcelProp, cache.ped, GetPedBoneIndex(cache.ped, p.bone),
        p.offset.x, p.offset.y, p.offset.z, p.rotation.x, p.rotation.y, p.rotation.z,
        true, true, false, true, 1, true)
    TaskPlayAnim(cache.ped, p.dict, p.anim, 8.0, -8.0, -1, 49, 0, false, false, false)

    CreateThread(function()
        while parcelProp do
            -- pas de course, de saut, d'arme ni de véhicule avec un colis dans les bras
            DisableControlAction(0, 21, true)
            DisableControlAction(0, 22, true)
            DisableControlAction(0, 23, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 140, true)
            if not IsEntityPlayingAnim(cache.ped, p.dict, p.anim, 3) and not IsPedRagdoll(cache.ped) then
                TaskPlayAnim(cache.ped, p.dict, p.anim, 8.0, -8.0, -1, 49, 0, false, false, false)
            end
            if IsEntityDead(cache.ped) then stopCarrying() end
            Wait(0)
        end
    end)
end

-- Adresse à livrer ----------------------------------------------------------------------------

local function clearStop()
    if stopBlip and DoesBlipExist(stopBlip) then RemoveBlip(stopBlip) end
    stopBlip = nil
    if stopZone then exports.ox_target:removeZone(stopZone) end
    stopZone = nil
end

local deliver -- défini plus bas

local function showStop(setWaypoint)
    clearStop()
    if not round then return end
    local stop = round.stops[round.current]
    if not stop then return end

    stopBlip = AddBlipForCoord(stop.x, stop.y, stop.z)
    SetBlipSprite(stopBlip, 478)
    SetBlipColour(stopBlip, 5)
    SetBlipScale(stopBlip, 0.85)
    SetBlipRoute(stopBlip, true)
    SetBlipRouteColour(stopBlip, 5)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(locale('blip_stop', round.current, #round.stops))
    EndTextCommandSetBlipName(stopBlip)
    if setWaypoint ~= false then SetNewWaypoint(stop.x, stop.y) end

    stopZone = exports.ox_target:addSphereZone({
        coords = stop,
        radius = 1.6,
        debug = false,
        options = {
            {
                name = 'aip_livraison_deliver',
                icon = 'fa-solid fa-box',
                label = locale('target_deliver'),
                distance = 2.5,
                canInteract = function() return round ~= nil and round.carrying end,
                onSelect = function() deliver() end,
            },
        },
    })
end

local function endRound()
    round = nil
    clearStop()
    stopCarrying()
end

deliver = function()
    if busy or not round or not round.carrying then return end
    busy = true
    local ok = lib.progressBar({
        duration = config.deliverDuration,
        label = locale('progress_deliver'),
        canCancel = true,
        disable = { move = true, car = true, combat = true },
    })
    if ok then
        local result = lib.callback.await('aip_livraison:server:deliver', false)
        if result then
            stopCarrying()
            if result.finished then
                endRound()
                notify('back_to_depot', 'inform')
            else
                round = result.round
                showStop(true)
                notify('next_stop', 'inform', streetName(round.stops[round.current]))
            end
        end
    end
    busy = false
end

-- Fourgon : prendre / remettre un colis (Alt à l'arrière) -------------------------------------------

local function isRoundVan(entity)
    return round ~= nil and NetworkGetEntityIsNetworked(entity) and NetworkGetNetworkIdFromEntity(entity) == round.van
end

local function isBehind(entity)
    local offset = GetOffsetFromEntityGivenWorldCoords(entity, GetEntityCoords(cache.ped))
    return offset.y < -1.0
end

local function openRearDoors(veh)
    SetVehicleDoorOpen(veh, 2, false, false)
    SetVehicleDoorOpen(veh, 3, false, false)
    SetTimeout(3000, function()
        if DoesEntityExist(veh) then
            SetVehicleDoorShut(veh, 2, false)
            SetVehicleDoorShut(veh, 3, false)
        end
    end)
end

exports.ox_target:addGlobalVehicle({
    {
        name = 'aip_livraison_take',
        icon = 'fa-solid fa-box-open',
        label = locale('target_take'),
        distance = 2.5,
        canInteract = function(entity)
            return not cache.vehicle and round ~= nil and not isLoading() and not round.carrying and isRoundVan(entity) and isBehind(entity)
        end,
        onSelect = function(data)
            if busy then return end
            busy = true
            local result = lib.callback.await('aip_livraison:server:takeParcel', false)
            if result == 'van_lost' then
                endRound()
            elseif result then
                round.carrying = true
                openRearDoors(data.entity)
                startCarrying()
                notify('parcel_taken', 'inform', streetName(round.stops[round.current]))
            end
            busy = false
        end,
    },
    {
        name = 'aip_livraison_load',
        icon = 'fa-solid fa-dolly',
        label = locale('target_load'),
        distance = 2.5,
        canInteract = function(entity)
            return isLoading() and round.carrying and isRoundVan(entity) and isBehind(entity)
        end,
        onSelect = function(data)
            if busy then return end
            busy = true
            local ok = lib.progressBar({
                duration = config.loadParcelDuration,
                label = locale('progress_load'),
                canCancel = true,
                disable = { move = true, car = true, combat = true },
            })
            if ok then
                local result = lib.callback.await('aip_livraison:server:loadParcel', false)
                if result == 'van_lost' then
                    endRound()
                elseif result then
                    round = result
                    openRearDoors(data.entity)
                    stopCarrying()
                    if not isLoading() then
                        showStop(true)
                        notify('next_stop', 'inform', streetName(round.stops[round.current]))
                    end
                end
            end
            busy = false
        end,
    },
    {
        name = 'aip_livraison_putback',
        icon = 'fa-solid fa-dolly',
        label = locale('target_putback'),
        distance = 2.5,
        canInteract = function(entity)
            return round ~= nil and not isLoading() and round.carrying and isRoundVan(entity) and isBehind(entity)
        end,
        onSelect = function(data)
            if lib.callback.await('aip_livraison:server:putBack', false) then
                round.carrying = false
                openRearDoors(data.entity)
                stopCarrying()
            end
        end,
    },
})

-- Commencer / arrêter une tournée (appelé par le menu F6) ------------------------------------------

local function findVan()
    local coords = GetEntityCoords(cache.ped)
    if cache.vehicle and Entity(cache.vehicle).state.aipServiceJob == config.job then return cache.vehicle end
    local best, bestDist
    for _, v in ipairs(lib.getNearbyVehicles(coords, config.vanDistance, true)) do
        if Entity(v.vehicle).state.aipServiceJob == config.job then
            local d = #(coords - v.coords)
            if not bestDist or d < bestDist then best, bestDist = v.vehicle, d end
        end
    end
    return best
end

local function startRound()
    if busy then return end
    if round then return notify('already_on_round', 'error') end

    local van = findVan()
    if not van then return notify('no_van', 'error') end
    local netId = NetworkGetNetworkIdFromEntity(van)

    if not lib.callback.await('aip_livraison:server:canLoad', false, netId) then return end

    local data = lib.callback.await('aip_livraison:server:start', false, netId)
    if data then round = data end
end

local function cancelRound(silent)
    if not round then return end
    lib.callback.await('aip_livraison:server:cancel', false)
    endRound()
    if not silent then notify('round_cancelled', 'inform') end
end

exports('StartRound', startRound)
exports('CancelRound', function() cancelRound(false) end)
exports('ShowRoute', function()
    if not round then return notify('no_round', 'error') end
    if isLoading() then return notify('still_loading', 'error', round.loaded, #round.stops) end
    showStop(true)
    notify('next_stop', 'inform', streetName(round.stops[round.current]))
end)
exports('GetStatus', function()
    if not round then return nil end
    return {
        loading = isLoading(),
        loaded = round.loaded,
        current = round.current,
        total = #round.stops,
        carrying = round.carrying,
        earned = round.earned,
    }
end)

-- Fin de service, changement de métier, fourgon disparu -> la tournée s'arrête --------------------------

local function checkJob()
    local j = job()
    if round and (not j or j.name ~= config.job or not j.onduty) then
        cancelRound(true)
        notify('round_stopped_duty', 'inform')
    end
end

CreateThread(function()
    while true do
        Wait(3000)
        if round and NetworkDoesNetworkIdExist(round.van) then
            local veh = NetworkGetEntityFromNetworkId(round.van)
            if veh ~= 0 and DoesEntityExist(veh) and IsEntityDead(veh) then
                cancelRound(true)
                notify('van_lost', 'error')
            end
        end
    end
end)

-- Piles de colis du dépôt ---------------------------------------------------------------------

local function clearPiles()
    for _, obj in ipairs(pileObjects) do
        if DoesEntityExist(obj) then DeleteEntity(obj) end
    end
    for _, zone in ipairs(pileZones) do exports.ox_target:removeZone(zone) end
    pileObjects, pileZones = {}, {}
end

local function takeFromPile()
    if busy or not isLoading() or round.carrying then return end
    busy = true
    if lib.callback.await('aip_livraison:server:takeFromPile', false) then
        round.carrying = true
        startCarrying()
        notify('carry_to_van', 'inform', round.loaded + 1, #round.stops)
    end
    busy = false
end

local function buildPiles(list)
    clearPiles()
    if type(list) ~= 'table' then return end
    -- si le modèle de config.lua n'existe pas dans le jeu, on prend un simple carton à la place
    local model = joaat(config.pileModel)
    if not IsModelInCdimage(model) then
        print(('^3[aip_livraison] modèle de pile introuvable : %s, carton utilisé à la place^0'):format(config.pileModel))
        model = joaat(config.parcel.model)
    end
    lib.requestModel(model)
    for _, c in ipairs(list) do
        local obj = CreateObjectNoOffset(model, c.x, c.y, c.z, false, false, false)
        SetEntityHeading(obj, c.w or 0.0)
        PlaceObjectOnGroundProperly(obj)
        FreezeEntityPosition(obj, true)
        SetEntityInvincible(obj, true)
        pileObjects[#pileObjects + 1] = obj

        pileZones[#pileZones + 1] = exports.ox_target:addSphereZone({
            coords = vec3(c.x, c.y, c.z),
            radius = 1.5,
            debug = false,
            options = {
                {
                    name = 'aip_livraison_pile',
                    icon = 'fa-solid fa-box',
                    label = locale('target_pile'),
                    distance = 3.0,
                    canInteract = function() return isLoading() and not round.carrying and not cache.vehicle end,
                    onSelect = takeFromPile,
                },
            },
        })
    end
    SetModelAsNoLongerNeeded(model)
end

RegisterNetEvent('aip_livraison:client:piles', buildPiles)

local function refreshPiles()
    buildPiles(lib.callback.await('aip_livraison:server:getPiles', false))
end

-- Blips du dépôt (les garages de service du métier livreur) ------------------------------------------

local function clearDepotBlips()
    for _, b in ipairs(depotBlips) do
        if DoesBlipExist(b) then RemoveBlip(b) end
    end
    depotBlips = {}
end

local function buildDepotBlips(points)
    clearDepotBlips()
    if not isLivreur() or type(points) ~= 'table' then return end
    local list = points[config.job] and points[config.job].garage or {}
    for _, c in ipairs(list) do
        local b = AddBlipForCoord(c.x, c.y, c.z)
        SetBlipSprite(b, config.depotBlip.sprite)
        SetBlipColour(b, config.depotBlip.colour)
        SetBlipScale(b, config.depotBlip.scale)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(locale('blip_depot'))
        EndTextCommandSetBlipName(b)
        depotBlips[#depotBlips + 1] = b
    end
end

local function refreshDepotBlips()
    buildDepotBlips(lib.callback.await('aip_service:getPoints', false))
end

RegisterNetEvent('aip_service:client:refresh', buildDepotBlips)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1000)
    refreshDepotBlips()
    refreshPiles()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function()
    Wait(200)
    checkJob()
    refreshDepotBlips()
end)

RegisterNetEvent('QBCore:Client:SetDuty', function()
    Wait(200)
    checkJob()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    endRound()
    clearDepotBlips()
    clearPiles()
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= cache.resource or not LocalPlayer.state.isLoggedIn then return end
    refreshDepotBlips()
    refreshPiles()
    local data = lib.callback.await('aip_livraison:server:getRound', false)
    if data then
        round = data
        round.carrying = false
        lib.callback.await('aip_livraison:server:resetCarry', false)
        if not isLoading() then showStop(false) end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end
    clearStop()
    stopCarrying()
    clearDepotBlips()
    clearPiles()
end)

-- Menu admin des adresses (/adresselivraison) : ne bloque pas le personnage ------------------------

RegisterNetEvent('aip_livraison:client:adminMenu', function(addresses, piles)
    piles = piles or {}
    local actions = {} -- actions[n° de ligne] = { kind, index }
    local options = {}

    local function add(option, action)
        options[#options + 1] = option
        actions[#options] = action
    end

    add({ label = locale('admin_add_pile'), description = locale('admin_add_pile_desc'), icon = 'boxes-stacked' }, { kind = 'addPile' })
    for i, c in ipairs(piles) do
        add({ label = locale('admin_pile', i, streetName(c)), values = { locale('admin_goto'), locale('admin_delete') }, icon = 'box' },
            { kind = 'pile', index = i, coords = c })
    end
    add({ label = locale('admin_add'), description = locale('admin_add_desc'), icon = 'plus' }, { kind = 'addAddress' })
    for i, c in ipairs(addresses) do
        add({ label = locale('admin_address', i, streetName(c)), values = { locale('admin_goto'), locale('admin_delete') }, icon = 'house' },
            { kind = 'address', index = i, coords = c })
    end

    lib.registerMenu({
        id = 'aip_livraison_admin',
        title = locale('admin_title', #piles, #addresses),
        position = 'top-left',
        options = options,
    }, function(selected, scrollIndex)
        local action = actions[selected]
        if not action then return end
        local ped = cache.ped

        if action.kind == 'addPile' then
            -- la pile est posée 1,5 m devant soi, tournée vers soi
            local c = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.5, 0.0)
            local heading = (GetEntityHeading(ped) + 180.0) % 360.0
            return TriggerServerEvent('aip_livraison:server:addPile', vec4(c.x, c.y, c.z, heading))
        elseif action.kind == 'addAddress' then
            local c = GetEntityCoords(ped)
            return TriggerServerEvent('aip_livraison:server:addAddress', vec3(c.x, c.y, c.z))
        end

        if scrollIndex == 2 then
            local event = action.kind == 'pile' and 'aip_livraison:server:removePile' or 'aip_livraison:server:removeAddress'
            TriggerServerEvent(event, action.index)
        else
            local c = action.coords
            local offset = action.kind == 'pile' and 1.5 or 0.0
            SetEntityCoords(ped, c.x + offset, c.y, c.z - 0.9, false, false, false, false)
            lib.showMenu('aip_livraison_admin', selected)
        end
    end)
    lib.showMenu('aip_livraison_admin')
end)
