-- ============================================================================================
--  EN: Client bridge. Open file: adapt it if your server uses other scripts (target, fuel, notify...).
--  FR : Pont client. Fichier ouvert : adaptez-le si votre serveur utilise d'autres scripts (target, essence, notifications...).
-- ============================================================================================
Bridge = {}

local function detectFramework()
    if Config.Framework ~= 'auto' then return Config.Framework end
    if GetResourceState('qbx_core') ~= 'missing' then return 'qbx' end
    if GetResourceState('qb-core') ~= 'missing' then return 'qb' end
    if GetResourceState('es_extended') ~= 'missing' then return 'esx' end
    return 'none'
end

local fw = detectFramework()
Bridge.framework = fw
Bridge.hasDuty = fw == 'qbx' or fw == 'qb'

local QBCore, ESX
local function qb()
    QBCore = QBCore or exports['qb-core']:GetCoreObject()
    return QBCore
end
local function esx()
    ESX = ESX or exports.es_extended:getSharedObject()
    return ESX
end

-- Returns { name, grade (number), onDuty (boolean) } or nil
function Bridge.getJob()
    local job
    if fw == 'qbx' then
        local data = exports.qbx_core:GetPlayerData()
        job = data and data.job
    elseif fw == 'qb' then
        local data = qb().Functions.GetPlayerData()
        job = data and data.job
    elseif fw == 'esx' then
        local data = esx().GetPlayerData()
        job = data and data.job
        if not job then return nil end
        return { name = job.name, grade = tonumber(job.grade) or 0, onDuty = job.onDuty ~= false }
    end
    if not job then return nil end
    return { name = job.name, grade = job.grade and tonumber(job.grade.level) or 0, onDuty = job.onduty == true }
end

function Bridge.isLoaded()
    if fw == 'esx' then return esx().IsPlayerLoaded() end
    return LocalPlayer.state.isLoggedIn == true
end

local events = {
    loaded = { qbx = { 'QBCore:Client:OnPlayerLoaded' }, qb = { 'QBCore:Client:OnPlayerLoaded' }, esx = { 'esx:playerLoaded' } },
    unload = { qbx = { 'QBCore:Client:OnPlayerUnload' }, qb = { 'QBCore:Client:OnPlayerUnload' }, esx = { 'esx:onPlayerLogout' } },
    job = {
        qbx = { 'QBCore:Client:OnJobUpdate', 'QBCore:Client:SetDuty', 'QBCore:Player:SetPlayerData' },
        qb = { 'QBCore:Client:OnJobUpdate', 'QBCore:Client:SetDuty', 'QBCore:Player:SetPlayerData' },
        esx = { 'esx:setJob' },
    },
}

local function listen(kind, cb, delay)
    for _, name in ipairs(events[kind][fw] or {}) do
        RegisterNetEvent(name, function() SetTimeout(delay, cb) end)
    end
end

function Bridge.onLoaded(cb) listen('loaded', cb, 1000) end
function Bridge.onUnload(cb) listen('unload', cb, 0) end
function Bridge.onJobChange(cb) listen('job', cb, 200) end

-- Target ------------------------------------------------------------------------------------
-- Options format: { name, icon, label, distance, canInteract = function(entity), onSelect = function(entity) }

local target = Config.Target
if target == 'auto' then
    if GetResourceState('ox_target') ~= 'missing' then target = 'ox_target'
    elseif GetResourceState('qb-target') ~= 'missing' then target = 'qb-target'
    else target = 'none' end
end
Bridge.target = target
if target == 'none' then print(('^1[%s] %s^0'):format(RES, locale('console_no_target'))) end

function Bridge.waitTarget()
    if target == 'none' then return end
    while GetResourceState(target) ~= 'started' do Wait(250) end
end

local function oxOptions(options)
    local out = {}
    for i, o in ipairs(options) do
        out[i] = {
            name = o.name, icon = o.icon, label = o.label, distance = o.distance,
            canInteract = o.canInteract and function(entity) return o.canInteract(entity) end or nil,
            onSelect = function(data) o.onSelect(data.entity) end,
        }
    end
    return out
end

local function qbOptions(options)
    local out, distance = {}, 0.0
    for i, o in ipairs(options) do
        out[i] = {
            type = 'client', icon = o.icon, label = o.label,
            canInteract = o.canInteract and function(entity) return o.canInteract(entity) end or nil,
            action = function(entity) o.onSelect(entity) end,
        }
        distance = math.max(distance, o.distance or 2.5)
    end
    return out, distance
end

local function names(options, field)
    local out = {}
    for i, o in ipairs(options) do out[i] = o[field] end
    return out
end

function Bridge.addSphere(name, coords, radius, options)
    if target == 'ox_target' then
        return exports.ox_target:addSphereZone({ coords = coords, radius = radius, debug = false, options = oxOptions(options) })
    elseif target == 'qb-target' then
        local opts, distance = qbOptions(options)
        exports['qb-target']:AddCircleZone(name, coords, radius, { name = name, debugPoly = false, useZ = true }, { options = opts, distance = distance })
        return name
    end
end

function Bridge.removeZone(handle)
    if not handle then return end
    if target == 'ox_target' then exports.ox_target:removeZone(handle)
    elseif target == 'qb-target' then exports['qb-target']:RemoveZone(handle) end
end

local globalVehicleLabels = {}
function Bridge.addGlobalVehicle(options)
    if target == 'ox_target' then
        exports.ox_target:addGlobalVehicle(oxOptions(options))
    elseif target == 'qb-target' then
        local opts, distance = qbOptions(options)
        exports['qb-target']:AddGlobalVehicle({ options = opts, distance = distance })
        for _, label in ipairs(names(options, 'label')) do globalVehicleLabels[#globalVehicleLabels + 1] = label end
    end
end

function Bridge.addEntity(entity, options)
    if target == 'ox_target' then
        exports.ox_target:addLocalEntity(entity, oxOptions(options))
    elseif target == 'qb-target' then
        local opts, distance = qbOptions(options)
        exports['qb-target']:AddTargetEntity(entity, { options = opts, distance = distance })
    end
end

function Bridge.removeEntity(entity, options)
    if target == 'ox_target' then
        exports.ox_target:removeLocalEntity(entity, names(options, 'name'))
    elseif target == 'qb-target' then
        exports['qb-target']:RemoveTargetEntity(entity, names(options, 'label'))
    end
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= RES or target ~= 'qb-target' or #globalVehicleLabels == 0 then return end
    exports['qb-target']:RemoveGlobalVehicle(globalVehicleLabels)
end)

-- Fuel --------------------------------------------------------------------------------------

local fuel = Config.Van.fuel
if fuel == 'auto' then
    fuel = 'none'
    for _, name in ipairs({ 'ox_fuel', 'LegacyFuel', 'cdn-fuel', 'ps-fuel' }) do
        if GetResourceState(name) ~= 'missing' then fuel = name break end
    end
end

function Bridge.setFuel(vehicle)
    -- ox_fuel: the server already set the "fuel" state bag / ox_fuel : le serveur a déjà réglé l'état « fuel »
    if fuel == 'none' or fuel == 'ox_fuel' then return end
    pcall(function() exports[fuel]:SetFuel(vehicle, 100.0) end)
end

-- Notifications and progress ----------------------------------------------------------------

function Bridge.notify(text, kind)
    lib.notify({ title = locale('title'), description = text, type = kind or 'inform' })
end

function Bridge.progress(duration, label)
    local data = {
        duration = duration, label = label, canCancel = true,
        disable = { move = true, car = true, combat = true },
    }
    if Config.Round.progress == 'circle' then
        data.position = 'bottom'
        return lib.progressCircle(data)
    end
    return lib.progressBar(data)
end
