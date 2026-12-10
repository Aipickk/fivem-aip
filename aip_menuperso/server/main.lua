local config = require 'config'

local MAX_MUGSHOT_LENGTH = 512 * 1024
local cooldowns = {}

local validCards = {}
for i = 1, #config.cards do
    validCards[config.cards[i].item] = true
end

local function notify(target, key, kind, ...)
    TriggerClientEvent('ox_lib:notify', target, {
        title = locale('title'),
        description = locale(key, ...),
        type = kind or 'inform',
    })
end

local function formatMoney(amount)
    local s = tostring(math.floor(tonumber(amount) or 0))
    local formatted = s:reverse():gsub('(%d%d%d)', '%1 '):reverse()
    return (formatted:gsub('^ ', ''))
end

local function characterName(player)
    local info = player and player.PlayerData and player.PlayerData.charinfo
    if not info then return nil end
    return ('%s %s'):format(info.firstname or '', info.lastname or '')
end

local function distanceBetween(a, b)
    return #(GetEntityCoords(GetPlayerPed(a)) - GetEntityCoords(GetPlayerPed(b)))
end

local function isNear(src, target, maxDistance)
    if not target or target == src or not GetPlayerName(target) then return false end
    if GetPlayerRoutingBucket(src) ~= GetPlayerRoutingBucket(target) then return false end
    return distanceBetween(src, target) <= maxDistance + 2.0
end

---Anti-spam : une action toutes les secondes par joueur
local function onCooldown(src)
    local now = GetGameTimer()
    if cooldowns[src] and cooldowns[src] > now then return true end
    cooldowns[src] = now + 1000
    return false
end

-- Noms des joueurs proches (pour choisir à qui donner de l'argent)
lib.callback.register('aip_menuperso:server:getNames', function(source, ids)
    local names = {}
    if type(ids) ~= 'table' then return names end

    for i = 1, math.min(#ids, 20) do
        local id = tonumber(ids[i])
        if id and isNear(source, id, config.give.distance) then
            local name = characterName(exports.qbx_core:GetPlayer(id))
            if name then names[tostring(id)] = ('%s (%d)'):format(name, id) end
        end
    end
    return names
end)

-- Donner de l'argent liquide ----------------------------------------------------------------

RegisterNetEvent('aip_menuperso:server:giveCash', function(target, amount)
    local src = source
    target = tonumber(target)
    amount = math.floor(tonumber(amount) or 0)

    if not target or target == src or amount < 1 or amount > config.give.max then return end
    if onCooldown(src) then return end

    local giver = exports.qbx_core:GetPlayer(src)
    local receiver = exports.qbx_core:GetPlayer(target)
    if not giver or not receiver then return end

    if not isNear(src, target, config.give.distance) then
        return notify(src, 'too_far', 'error')
    end

    if (giver.PlayerData.money.cash or 0) < amount then
        return notify(src, 'not_enough_cash', 'error')
    end

    local giverName = characterName(giver) or tostring(src)
    local receiverName = characterName(receiver) or tostring(target)

    if not giver.Functions.RemoveMoney('cash', amount, ('Don à %s'):format(receiverName)) then
        return notify(src, 'not_enough_cash', 'error')
    end

    if not receiver.Functions.AddMoney('cash', amount, ('Don de %s'):format(giverName)) then
        giver.Functions.AddMoney('cash', amount, 'Don annulé')
        return notify(src, 'give_failed', 'error')
    end

    notify(src, 'give_done', 'success', formatMoney(amount), receiverName)
    notify(target, 'give_received', 'success', giverName, formatMoney(amount))
    TriggerClientEvent('aip_menuperso:client:giveAnim', src)
    TriggerClientEvent('aip_menuperso:client:giveAnim', target)
end)

-- Papiers (affichage de qbx_idcard) ---------------------------------------------------------

local function isValidMugShot(mugShot)
    return type(mugShot) == 'string'
        and #mugShot <= MAX_MUGSHOT_LENGTH
        and mugShot:find('^data:image/[%w.+-]+;base64,') ~= nil
end

local function sexLabel(metadata, charinfo)
    local sex = metadata.sex
    if sex == nil then sex = (charinfo.gender == 1) and 'F' or 'M' end
    return (sex == 'F' or sex == 1) and locale('sex_female') or locale('sex_male')
end

RegisterNetEvent('aip_menuperso:server:showCard', function(item, target)
    local src = source
    if type(item) ~= 'string' or not validCards[item] then return end
    if onCooldown(src) then return end

    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local slots = exports.ox_inventory:Search(src, 'slots', item)
    local slot = slots and slots[1]
    if not slot then
        return notify(src, 'no_card', 'error')
    end

    target = tonumber(target)
    if target and not isNear(src, target, config.showDistance) then
        return notify(src, 'too_far', 'error')
    end

    local metadata = slot.metadata or {}

    -- Première utilisation : on prend la photo du personnage pour la carte (comme qbx_idcard)
    if not isValidMugShot(metadata.mugShot) then
        local mugShot = lib.callback.await('um-idcard:client:callBack:getMugShot', src)
        if not isValidMugShot(mugShot) then
            return notify(src, 'photo_failed', 'error')
        end
        local fresh = exports.ox_inventory:GetSlot(src, slot.slot)
        if not fresh or fresh.name ~= item then return end
        metadata = fresh.metadata or {}
        metadata.mugShot = mugShot
        exports.ox_inventory:SetMetadata(src, slot.slot, metadata)
    end

    local data = player.PlayerData
    local charinfo = data.charinfo or {}
    local card = {
        citizenid = metadata.citizenid or data.citizenid,
        firstname = metadata.firstname or charinfo.firstname,
        lastname = metadata.lastname or charinfo.lastname,
        birthdate = metadata.birthdate or charinfo.birthdate,
        sex = sexLabel(metadata, charinfo),
        nationality = metadata.nationality or charinfo.nationality,
        cardtype = item,
        mugShot = metadata.mugShot,
        badge = metadata.badge,
    }

    TriggerClientEvent('um-idcard:client:startAnim', src, item)
    TriggerClientEvent('um-idcard:client:sendData', target or src, card)

    if target then
        local label = exports.ox_inventory:Items(item)
        label = label and label.label or item
        notify(src, 'card_shown', 'success', label, characterName(exports.qbx_core:GetPlayer(target)) or target)
        notify(target, 'card_received', 'inform', characterName(player) or src, label)
    end
end)

AddEventHandler('playerDropped', function()
    cooldowns[source] = nil
end)
