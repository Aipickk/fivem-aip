-- ============================================================================================
--  EN: Client bridge. Open file: adapt it if your server uses another target script.
--  FR : Pont client. Fichier ouvert : adaptez-le si votre serveur utilise un autre script de ciblage.
-- ============================================================================================
Bridge = {}

local target = Config.Target
if target == 'auto' then
    if GetResourceState('ox_target') ~= 'missing' then target = 'ox_target'
    elseif GetResourceState('qb-target') ~= 'missing' then target = 'qb-target'
    else target = 'none' end
end
Bridge.target = target
if target == 'none' then print(('^1[%s] %s^0'):format(RES, locale('console_no_target'))) end

-- options = { { label, icon, onSelect, canInteract } }
function Bridge.addZone(name, coords, options)
    local pos = vector3(coords.x, coords.y, coords.z)
    if target == 'ox_target' then
        local opts = {}
        for i, o in ipairs(options) do
            opts[i] = { name = name .. '_' .. i, label = o.label, icon = o.icon, onSelect = o.onSelect, canInteract = o.canInteract, distance = 2.0 }
        end
        return { kind = 'ox', id = exports.ox_target:addSphereZone({ coords = pos, radius = Config.InteractRadius, options = opts }) }
    elseif target == 'qb-target' then
        local opts = {}
        for i, o in ipairs(options) do
            opts[i] = { label = o.label, icon = o.icon, action = o.onSelect, canInteract = o.canInteract }
        end
        exports['qb-target']:AddCircleZone(name, pos, Config.InteractRadius, { name = name, useZ = true }, { options = opts, distance = 2.0 })
        return { kind = 'qb', id = name }
    end
end

function Bridge.removeZone(zone)
    if not zone then return end
    if zone.kind == 'ox' then exports.ox_target:removeZone(zone.id)
    elseif zone.kind == 'qb' then exports['qb-target']:RemoveZone(zone.id) end
end
