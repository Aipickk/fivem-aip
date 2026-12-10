local config = require 'config'

local busy = {}

local function notify(source, key, kind, ...)
    TriggerClientEvent('ox_lib:notify', source, {
        title = locale('title'),
        description = locale(key, ...),
        type = kind or 'inform',
    })
end

-- Réparation avec le kit qui se trouve dans l'emplacement `slot` de l'inventaire du joueur.
-- La réparation se fait chez le joueur, puis l'usure du kit est gérée ici.
local function runKit(source, kitType, slot, itemName)
    local kit = config.kits[kitType]
    if not kit or busy[source] then return end

    local before = exports.ox_inventory:GetSlot(source, slot)
    if not before or before.name ~= itemName then return end

    busy[source] = true
    local repaired = lib.callback.await('aip_reparation:repair', source, kitType)
    busy[source] = nil
    if not repaired then return end

    -- Vérifie que le kit est toujours au même endroit (pas jeté ou déplacé pendant la réparation)
    local after = exports.ox_inventory:GetSlot(source, slot)
    if not after or after.name ~= itemName then return end

    local durability = (after.metadata and tonumber(after.metadata.durability)) or 100
    local newDurability = durability - (100 / kit.uses)

    if newDurability <= 0.5 then
        exports.ox_inventory:RemoveItem(source, itemName, 1, nil, slot)
        notify(source, 'kit_worn_out', 'inform', after.label or itemName)
    else
        exports.ox_inventory:SetDurability(source, slot, math.floor(newDurability * 10 + 0.5) / 10)
    end
end

-- Utilisation depuis l'inventaire
local function useKit(kitType)
    return function(event, item, inventory, slot)
        if event ~= 'usingItem' then return end
        runKit(inventory.id, kitType, slot, item.name)
        -- false : ox_inventory ne retire pas le kit lui-même, l'usure est gérée dans runKit
        return false
    end
end

exports('repairkit', useKit('basic'))
exports('advancedrepairkit', useKit('advanced'))

-- Utilisation depuis le menu métier (F6) : prend le premier kit utilisable de l'inventaire
RegisterNetEvent('aip_reparation:server:useKit', function(kitType)
    local src = source
    local kit = config.kits[kitType]
    if not kit then return end

    local slots = exports.ox_inventory:Search(src, 'slots', kit.item) or {}
    for _, data in pairs(slots) do
        local durability = data.metadata and tonumber(data.metadata.durability)
        if not durability or durability > 0 then
            return runKit(src, kitType, data.slot, kit.item)
        end
    end

    notify(src, kitType == 'advanced' and 'no_kit_advanced' or 'no_kit_basic', 'error')
end)

AddEventHandler('playerDropped', function()
    busy[source] = nil
end)

-- Ancien comptoir unique (désactivé par défaut, voir aip_garages)
if config.shop.enabled then
    exports.ox_inventory:RegisterShop('aip_fournitures_meca', {
        name = locale('shop_name'),
        groups = config.shop.groups,
        inventory = {
            { name = config.kits.basic.item, price = config.kits.basic.price },
            { name = config.kits.advanced.item, price = config.kits.advanced.price },
        },
    })
end
