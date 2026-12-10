-- ============================================================================================
--  aip_livraison - Client : tournée / round
-- ============================================================================================
Delivery = { round = nil, van = nil, busy = false } -- EN: shared with depot.lua and admin.lua
local D = Delivery
local stopBlip, stopZone, parcelProp

function Delivery.notify(key, kind, ...)
    Bridge.notify(locale(key, ...), kind)
end
local notify = Delivery.notify

function Delivery.isJob()
    if not Config.Job.required then return true end
    local job = Bridge.getJob()
    return job ~= nil and job.name == Config.Job.name
end

function Delivery.canWork()
    if not Config.Job.required then return true end
    local job = Bridge.getJob()
    if not job or job.name ~= Config.Job.name then return false end
    return not (Config.Job.requireDuty and Bridge.hasDuty) or job.onDuty
end

-- EN: Explains why the player cannot work / FR : Explique pourquoi le joueur ne peut pas travailler
local function checkWork()
    if D.canWork() then return true end
    notify(D.isJob() and 'not_on_duty' or 'not_job', 'error')
    return false
end

function Delivery.isLoading()
    return D.round ~= nil and D.round.loaded < #D.round.stops
end

function Delivery.streetName(c)
    local name = GetStreetNameFromHashKey(GetStreetNameAtCoord(c.x, c.y, c.z))
    if not name or name == '' then return locale('unknown_street') end
    return name
end

function Delivery.hasVan()
    if not D.van or not NetworkDoesNetworkIdExist(D.van) then return false end
    local veh = NetworkGetEntityFromNetworkId(D.van)
    return veh ~= 0 and DoesEntityExist(veh) and not IsEntityDead(veh)
end

-- Colis dans les bras / Parcel in the arms --------------------------------------------------
local function stopCarrying()
    if parcelProp and DoesEntityExist(parcelProp) then DeleteEntity(parcelProp) end
    parcelProp = nil
    StopAnimTask(cache.ped, Config.Carry.dict, Config.Carry.anim, 1.0)
end
Delivery.stopCarrying = stopCarrying

function Delivery.startCarrying()
    stopCarrying()
    local c = Config.Carry
    lib.requestAnimDict(c.dict)
    lib.requestModel(c.model)
    local coords = GetEntityCoords(cache.ped)
    local prop = CreateObject(joaat(c.model), coords.x, coords.y, coords.z + 0.2, true, true, false)
    SetModelAsNoLongerNeeded(joaat(c.model))
    AttachEntityToEntity(prop, cache.ped, GetPedBoneIndex(cache.ped, c.bone),
        c.offset.x, c.offset.y, c.offset.z, c.rotation.x, c.rotation.y, c.rotation.z,
        true, true, false, true, 1, true)
    TaskPlayAnim(cache.ped, c.dict, c.anim, 8.0, -8.0, -1, 49, 0, false, false, false)
    parcelProp = prop

    CreateThread(function()
        while parcelProp == prop do
            for _, control in ipairs(c.disableControls or {}) do DisableControlAction(0, control, true) end
            if not IsEntityPlayingAnim(cache.ped, c.dict, c.anim, 3) and not IsPedRagdoll(cache.ped) then
                TaskPlayAnim(cache.ped, c.dict, c.anim, 8.0, -8.0, -1, 49, 0, false, false, false)
            end
            if IsEntityDead(cache.ped) then stopCarrying() end
            Wait(0)
        end
    end)
end

-- Adresse à livrer / Delivery stop ----------------------------------------------------------
local function clearStop()
    if stopBlip and DoesBlipExist(stopBlip) then RemoveBlip(stopBlip) end
    stopBlip = nil
    Bridge.removeZone(stopZone)
    stopZone = nil
end

local deliver

local function showStop(setWaypoint)
    clearStop()
    local stop = D.round and D.round.stops[D.round.current]
    if not stop then return end
    local b = Config.Round.stopBlip
    stopBlip = AddBlipForCoord(stop.x, stop.y, stop.z)
    SetBlipSprite(stopBlip, b.sprite)
    SetBlipColour(stopBlip, b.colour)
    SetBlipScale(stopBlip, b.scale)
    if b.route then
        SetBlipRoute(stopBlip, true)
        SetBlipRouteColour(stopBlip, b.routeColour or b.colour)
    end
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(locale('blip_stop', D.round.current, #D.round.stops))
    EndTextCommandSetBlipName(stopBlip)
    if setWaypoint and Config.Round.setWaypoint then SetNewWaypoint(stop.x, stop.y) end

    stopZone = Bridge.addSphere('aip_livraison_stop', stop, Config.Distances.doorZone, {
        {
            name = 'aip_livraison_deliver',
            icon = 'fa-solid fa-box',
            label = locale('target_deliver'),
            distance = Config.Distances.target,
            canInteract = function() return D.round ~= nil and D.round.carrying end,
            onSelect = function() deliver() end,
        },
    })
end

local function nextStopMessage()
    showStop(true)
    notify('next_stop', 'inform', D.streetName(D.round.stops[D.round.current]))
end

function Delivery.endRound()
    D.round = nil
    clearStop()
    stopCarrying()
end

deliver = function()
    if D.busy or not D.round or not D.round.carrying then return end
    D.busy = true
    if Bridge.progress(Config.Round.deliverDuration, locale('progress_deliver')) then
        local result = lib.callback.await('aip_livraison:deliver', false)
        if result then
            stopCarrying()
            if result.finished then
                D.endRound()
                notify('back_to_depot', 'inform')
            else
                D.round = result.round
                nextStopMessage()
            end
        end
    end
    D.busy = false
end

-- Fourgon (Alt à l'arrière) / Van (Alt at the back) -----------------------------------------
local function isMyVan(entity)
    return D.van ~= nil and NetworkGetEntityIsNetworked(entity) and NetworkGetNetworkIdFromEntity(entity) == D.van
end

local function isBehind(entity)
    return GetOffsetFromEntityGivenWorldCoords(entity, GetEntityCoords(cache.ped)).y < Config.Distances.behindVan
end

local function openRearDoors(veh)
    for _, door in ipairs(Config.Van.rearDoors or {}) do SetVehicleDoorOpen(veh, door, false, false) end
    SetTimeout(3000, function()
        if not DoesEntityExist(veh) then return end
        for _, door in ipairs(Config.Van.rearDoors or {}) do SetVehicleDoorShut(veh, door, false) end
    end)
end

local function vanLost(result)
    if result == 'van_lost' then
        D.endRound()
        D.van = nil
        return true
    end
end

local vehicleOptions = {
    {
        name = 'aip_livraison_take',
        icon = 'fa-solid fa-box-open',
        label = locale('target_take'),
        distance = Config.Distances.target,
        canInteract = function(entity)
            return not cache.vehicle and D.round ~= nil and not D.isLoading() and not D.round.carrying and isMyVan(entity) and isBehind(entity)
        end,
        onSelect = function(entity)
            if D.busy then return end
            D.busy = true
            local result = lib.callback.await('aip_livraison:takeParcel', false)
            if not vanLost(result) and result then
                D.round.carrying = true
                openRearDoors(entity)
                D.startCarrying()
                notify('parcel_taken', 'inform', D.streetName(D.round.stops[D.round.current]))
            end
            D.busy = false
        end,
    },
    {
        name = 'aip_livraison_load',
        icon = 'fa-solid fa-dolly',
        label = locale('target_load'),
        distance = Config.Distances.target,
        canInteract = function(entity)
            return D.isLoading() and D.round.carrying and isMyVan(entity) and isBehind(entity)
        end,
        onSelect = function(entity)
            if D.busy then return end
            D.busy = true
            if Bridge.progress(Config.Round.loadDuration, locale('progress_load')) then
                local result = lib.callback.await('aip_livraison:loadParcel', false)
                if not vanLost(result) and result then
                    D.round = result
                    openRearDoors(entity)
                    stopCarrying()
                    if not D.isLoading() then nextStopMessage() end
                end
            end
            D.busy = false
        end,
    },
    {
        name = 'aip_livraison_putback',
        icon = 'fa-solid fa-dolly',
        label = locale('target_putback'),
        distance = Config.Distances.target,
        canInteract = function(entity)
            return D.round ~= nil and not D.isLoading() and D.round.carrying and isMyVan(entity) and isBehind(entity)
        end,
        onSelect = function(entity)
            if lib.callback.await('aip_livraison:putBack', false) then
                D.round.carrying = false
                openRearDoors(entity)
                stopCarrying()
            end
        end,
    },
    {
        name = 'aip_livraison_store',
        icon = 'fa-solid fa-warehouse',
        label = locale('target_store'),
        distance = Config.Distances.target,
        canInteract = function(entity)
            return not cache.vehicle and not (D.round and D.round.carrying) and isMyVan(entity)
        end,
        onSelect = function()
            if D.busy then return end
            D.busy = true
            if lib.callback.await('aip_livraison:storeVan', false) then
                D.endRound()
                D.van = nil
            end
            D.busy = false
        end,
    },
}

-- Actions (employé, menu, exports) / Actions (clerk, menu, exports) -------------------------
function Delivery.spawnVan(index)
    if D.busy or not checkWork() then return end
    D.busy = true
    local netId = lib.callback.await('aip_livraison:spawnVan', false, index)
    D.busy = false
    if not netId then return end
    D.van = netId
    CreateThread(function()
        local timeout = GetGameTimer() + 5000
        while not NetworkDoesNetworkIdExist(netId) and GetGameTimer() < timeout do Wait(100) end
        if NetworkDoesNetworkIdExist(netId) then Bridge.setFuel(NetworkGetEntityFromNetworkId(netId)) end
    end)
end

function Delivery.startRound()
    if D.busy or not checkWork() then return end
    if D.round then return notify('already_on_round', 'error') end
    D.busy = true
    local data = lib.callback.await('aip_livraison:startRound', false)
    if data then D.round = data end
    D.busy = false
end

function Delivery.cancelRound(silent)
    if not D.round then
        if not silent then notify('no_round', 'error') end
        return
    end
    lib.callback.await('aip_livraison:cancel', false)
    D.endRound()
    if not silent then notify('round_cancelled', 'inform') end
end

function Delivery.showRoute()
    if not D.round then return notify('no_round', 'error') end
    if D.isLoading() then return notify('still_loading', 'error', D.round.loaded, #D.round.stops) end
    nextStopMessage()
end

function Delivery.takeFromPile()
    if D.busy or not D.isLoading() or D.round.carrying then return end
    D.busy = true
    if lib.callback.await('aip_livraison:takeFromPile', false) then
        D.round.carrying = true
        D.startCarrying()
        notify('carry_to_van', 'inform', D.round.loaded + 1, #D.round.stops)
    end
    D.busy = false
end

exports('SpawnVan', function(index) D.spawnVan(index or 1) end)
exports('StartRound', function() D.startRound() end)
exports('ShowRoute', function() D.showRoute() end)
exports('CancelRound', function() D.cancelRound(false) end)
exports('GetStatus', function()
    local r = D.round
    if not r then return nil end
    return { loading = D.isLoading(), loaded = r.loaded, current = r.current, total = #r.stops, carrying = r.carrying, earned = r.earned }
end)

-- Menu de tournée (ne bloque pas le joueur) / Round menu (never blocks the player) ----------
local function openMenu()
    if not checkWork() then return end
    lib.registerMenu({
        id = 'aip_livraison_menu',
        title = locale('menu_title'),
        position = 'top-left',
        options = {
            { label = locale('menu_load'), description = locale('menu_load_desc'), icon = 'truck-ramp-box' },
            { label = locale('menu_route'), icon = 'route' },
            { label = locale('menu_cancel'), icon = 'xmark' },
        },
    }, function(selected)
        if selected == 1 then D.startRound()
        elseif selected == 2 then D.showRoute()
        elseif selected == 3 then D.cancelRound(false) end
    end)
    lib.showMenu('aip_livraison_menu')
end

if Config.Menu.command then RegisterCommand(Config.Menu.command, openMenu, false) end

lib.addKeybind({
    name = 'aip_livraison_menu',
    description = locale('keybind_desc'),
    defaultKey = (Config.Menu.key and Config.Menu.key ~= '') and Config.Menu.key or nil,
    onPressed = openMenu,
})

if Config.RadialMenu == 'ox_lib' then
    lib.addRadialItem({ id = 'aip_livraison', icon = 'box', label = locale('radial_label'), onSelect = openMenu })
elseif Config.RadialMenu == 'qb' then
    AddEventHandler('aip_livraison:client:radial', openMenu)
    local item = { id = 'aip_livraison', title = locale('radial_label'), icon = 'box', type = 'client', event = 'aip_livraison:client:radial', shouldClose = true }
    for _, res in ipairs({ 'qbx_radialmenu', 'qb-radialmenu' }) do
        if GetResourceState(res) == 'started' then
            pcall(function() exports[res]:AddOption(item) end)
            break
        end
    end
end

-- Service, métier, fourgon détruit / Duty, job, destroyed van -------------------------------
local function checkJob()
    if D.round and not D.canWork() then
        D.cancelRound(true)
        notify('round_stopped_duty', 'inform')
    end
end

CreateThread(function()
    while true do
        Wait(3000)
        if D.van and NetworkDoesNetworkIdExist(D.van) then
            local veh = NetworkGetEntityFromNetworkId(D.van)
            if veh ~= 0 and DoesEntityExist(veh) and IsEntityDead(veh) then
                if D.round then D.cancelRound(true) end
                D.van = nil
                notify('van_lost', 'error')
            end
        end
    end
end)

local function restore()
    D.refreshDepot()
    local state = lib.callback.await('aip_livraison:getState', false)
    D.van = state and state.van or nil
    if state and state.round then
        D.round = state.round
        D.round.carrying = false
        lib.callback.await('aip_livraison:resetCarry', false)
        if not D.isLoading() then showStop(false) end
    end
end

Bridge.onLoaded(restore)
Bridge.onJobChange(function()
    checkJob()
    D.refreshBlips()
end)
Bridge.onUnload(function()
    D.endRound()
    D.van = nil
    D.refreshBlips()
end)

CreateThread(function()
    Bridge.waitTarget()
    Bridge.addGlobalVehicle(vehicleOptions)
    if Bridge.isLoaded() then restore() end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    clearStop()
    stopCarrying()
end)
