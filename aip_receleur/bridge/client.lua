-- ============================================================================================
--  EN: Client bridge. Open file: adapt it if your server uses other scripts (target, notify...).
--  FR : Pont client. Fichier ouvert : adaptez-le si votre serveur utilise d'autres scripts (target, notifications...).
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

function Bridge.isLoaded()
    if fw == 'esx' then return exports.es_extended:getSharedObject().IsPlayerLoaded() end
    return LocalPlayer.state.isLoggedIn == true
end

local loadedEvents = { qbx = 'QBCore:Client:OnPlayerLoaded', qb = 'QBCore:Client:OnPlayerLoaded', esx = 'esx:playerLoaded' }

function Bridge.onLoaded(cb)
    local name = loadedEvents[fw]
    if name then RegisterNetEvent(name, function() SetTimeout(1000, cb) end) end
end

-- Target ------------------------------------------------------------------------------------
-- Options format: { name, icon, label, distance, onSelect = function(entity) }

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

function Bridge.addEntity(entity, options)
    if target == 'ox_target' then
        local out = {}
        for i, o in ipairs(options) do
            out[i] = { name = o.name, icon = o.icon, label = o.label, distance = o.distance, onSelect = function(data) o.onSelect(data.entity) end }
        end
        exports.ox_target:addLocalEntity(entity, out)
    elseif target == 'qb-target' then
        local out, distance = {}, 0.0
        for i, o in ipairs(options) do
            out[i] = { type = 'client', icon = o.icon, label = o.label, action = function(e) o.onSelect(e) end }
            distance = math.max(distance, o.distance or 2.5)
        end
        exports['qb-target']:AddTargetEntity(entity, { options = out, distance = distance })
    end
end

function Bridge.removeEntity(entity, options)
    local list = {}
    if target == 'ox_target' then
        for i, o in ipairs(options) do list[i] = o.name end
        exports.ox_target:removeLocalEntity(entity, list)
    elseif target == 'qb-target' then
        for i, o in ipairs(options) do list[i] = o.label end
        exports['qb-target']:RemoveTargetEntity(entity, list)
    end
end

-- Notifications -----------------------------------------------------------------------------

function Bridge.notify(text, kind)
    lib.notify({ title = locale('title'), description = text, type = kind or 'inform' })
end
