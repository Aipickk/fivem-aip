-- ============================================================================================
--  EN: Server bridge. Open file: adapt it if your server uses other scripts (framework, inventory, dispatch...).
--  FR : Pont serveur. Fichier ouvert : adaptez-le si votre serveur utilise d'autres scripts (framework, inventaire, dispatch...).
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
if fw == 'none' then print(('^1[%s] %s^0'):format(RES, locale('console_no_framework'))) end

local QBCore, ESX
local function qb()
    QBCore = QBCore or exports['qb-core']:GetCoreObject()
    return QBCore
end
local function esx()
    ESX = ESX or exports.es_extended:getSharedObject()
    return ESX
end

local function getPlayer(src)
    if fw == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    if fw == 'qb' then return qb().Functions.GetPlayer(src) end
    if fw == 'esx' then return esx().GetPlayerFromId(src) end
end

function Bridge.getIdentifier(src)
    local player = getPlayer(src)
    if not player then return nil end
    if fw == 'esx' then return player.identifier end
    return player.PlayerData.citizenid
end

-- Returns { name, type, onDuty } or nil
function Bridge.getJob(src)
    local player = getPlayer(src)
    if not player then return nil end
    if fw == 'esx' then
        local job = player.getJob()
        if not job then return nil end
        return { name = job.name, onDuty = job.onDuty ~= false }
    end
    local job = player.PlayerData.job
    if not job then return nil end
    return { name = job.name, type = job.type, onDuty = job.onduty == true }
end

-- Money -------------------------------------------------------------------------------------
-- account: 'cash', 'bank' or another account name / ou un autre nom de compte

local function accountName(account)
    if fw == 'esx' and account == 'cash' then return 'money' end
    return account
end

function Bridge.addMoney(src, account, amount, reason)
    if amount <= 0 then return true end
    local player = getPlayer(src)
    if not player then return false end
    if fw == 'esx' then
        player.addAccountMoney(accountName(account), amount, reason)
        return true
    end
    return player.Functions.AddMoney(account, amount, reason) ~= false
end

function Bridge.getMoney(src, account)
    local player = getPlayer(src)
    if not player then return 0 end
    if fw == 'esx' then
        local acc = player.getAccount(accountName(account))
        return acc and acc.money or 0
    end
    return player.PlayerData.money and player.PlayerData.money[account] or 0
end

function Bridge.removeMoney(src, account, amount, reason)
    if amount <= 0 then return true end
    local player = getPlayer(src)
    if not player then return false end
    if fw == 'esx' then
        local acc = player.getAccount(accountName(account))
        if not acc or acc.money < amount then return false end
        player.removeAccountMoney(accountName(account), amount, reason)
        return true
    end
    return player.Functions.RemoveMoney(account, amount, reason) == true
end

-- Inventory ---------------------------------------------------------------------------------

local inv = Config.Inventory
if inv == 'auto' then
    if GetResourceState('ox_inventory') ~= 'missing' then inv = 'ox_inventory'
    elseif fw == 'esx' then inv = 'esx'
    else inv = 'qb' end
end
Bridge.inventory = inv

function Bridge.itemLabel(name)
    if inv == 'ox_inventory' then
        local item = exports.ox_inventory:Items(name)
        return item and item.label or name
    elseif inv == 'esx' then
        local ok, label = pcall(function() return esx().GetItemLabel(name) end)
        return ok and label or name
    end
    local item = qb().Shared.Items[name]
    return item and item.label or name
end

function Bridge.countItem(src, name)
    if inv == 'ox_inventory' then return exports.ox_inventory:GetItemCount(src, name) or 0 end
    local player = getPlayer(src)
    if not player then return 0 end
    if inv == 'esx' then
        local item = player.getInventoryItem(name)
        return item and item.count or 0
    end
    local total = 0
    for _, item in pairs(player.Functions.GetItemsByName(name) or {}) do total = total + (item.amount or 0) end
    return total
end

function Bridge.removeItem(src, name, count)
    if inv == 'ox_inventory' then return exports.ox_inventory:RemoveItem(src, name, count) == true end
    local player = getPlayer(src)
    if not player then return false end
    if inv == 'esx' then
        player.removeInventoryItem(name, count)
        return true
    end
    return player.Functions.RemoveItem(name, count) == true
end

-- EN: Dirty money items, one entry per stack: { slot, count, worth (per unit, nil = unknown) }
-- FR : Objets d'argent sale, une entrée par pile : { slot, count, worth (par unité, nil = inconnue) }
function Bridge.getBills(src, item)
    local out, key = {}, Config.Laundering.worthKey
    if inv == 'ox_inventory' then
        for _, s in pairs(exports.ox_inventory:Search(src, 'slots', item) or {}) do
            out[#out + 1] = { slot = s.slot, count = s.count, worth = s.metadata and tonumber(s.metadata[key]) }
        end
    elseif inv == 'esx' then
        local count = Bridge.countItem(src, item)
        if count > 0 then out[1] = { count = count } end
    else
        local player = getPlayer(src)
        for _, s in pairs(player and player.Functions.GetItemsByName(item) or {}) do
            out[#out + 1] = { slot = s.slot, count = s.amount, worth = s.info and tonumber(s.info[key]) }
        end
    end
    return out
end

function Bridge.removeBills(src, item, bill, count)
    if inv == 'ox_inventory' then return exports.ox_inventory:RemoveItem(src, item, count, nil, bill.slot) == true end
    local player = getPlayer(src)
    if not player then return false end
    if inv == 'esx' then
        player.removeInventoryItem(item, count)
        return true
    end
    return player.Functions.RemoveItem(item, count, bill.slot) == true
end

-- Police alert ------------------------------------------------------------------------------
-- EN: Using a dispatch script (ps-dispatch, cd_dispatch...)? Replace this function.
-- FR : Vous utilisez un script de dispatch (ps-dispatch, cd_dispatch...) ? Remplacez cette fonction.
function Bridge.alertPolice(officers, coords)
    for _, id in ipairs(officers) do
        TriggerClientEvent('aip_receleur:client:policeAlert', id, coords)
    end
end

-- Notifications and logs --------------------------------------------------------------------

function Bridge.notify(src, text, kind)
    TriggerClientEvent('ox_lib:notify', src, { title = locale('title'), description = text, type = kind or 'inform' })
end

-- EN: Want a Discord webhook? Add it here. / FR : Envie d'un webhook Discord ? Ajoutez-le ici.
function Bridge.log(src, text)
    if not Config.Log then return end
    print(('[%s] %s (%s) %s'):format(RES, GetPlayerName(src) or '?', Bridge.getIdentifier(src) or '?', text))
end
