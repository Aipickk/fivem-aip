-- ============================================================================================
--  EN: Server bridge. Open file: adapt it if your server uses another framework or money system.
--  FR : Pont serveur. Fichier ouvert : adaptez-le si votre serveur utilise un autre framework ou système d'argent.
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
local function getPlayer(src)
    if fw == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    if fw == 'qb' then
        QBCore = QBCore or exports['qb-core']:GetCoreObject()
        return QBCore.Functions.GetPlayer(src)
    end
    if fw == 'esx' then
        ESX = ESX or exports.es_extended:getSharedObject()
        return ESX.GetPlayerFromId(src)
    end
end

-- EN: 'cash' / 'bank' -> ESX account name / FR : 'cash' / 'bank' -> nom du compte ESX
local function esxAccount(account) return account == 'cash' and 'money' or account end

-- EN: Unique character identifier / FR : Identifiant unique du personnage
function Bridge.getIdentifier(src)
    local p = getPlayer(src)
    if not p then return nil end
    if fw == 'esx' then return p.identifier end
    return p.PlayerData.citizenid
end

-- EN: Character name / FR : Nom du personnage
function Bridge.getName(src)
    local p = getPlayer(src)
    if not p then return GetPlayerName(src) or '?' end
    if fw == 'esx' then return p.getName() end
    local c = p.PlayerData.charinfo
    return c and (c.firstname .. ' ' .. c.lastname) or GetPlayerName(src)
end

function Bridge.getMoney(src, account)
    local p = getPlayer(src)
    if not p then return 0 end
    if fw == 'esx' then
        local acc = p.getAccount(esxAccount(account))
        return acc and acc.money or 0
    end
    return p.PlayerData.money[account] or 0
end

function Bridge.removeMoney(src, account, amount, reason)
    local p = getPlayer(src)
    if not p or amount < 0 then return false end
    if fw == 'esx' then
        if Bridge.getMoney(src, account) < amount then return false end
        p.removeAccountMoney(esxAccount(account), amount, reason)
        return true
    end
    return p.Functions.RemoveMoney(account, amount, reason) and true or false
end

function Bridge.addMoney(src, account, amount, reason)
    local p = getPlayer(src)
    if not p or amount <= 0 then return false end
    if fw == 'esx' then
        p.addAccountMoney(esxAccount(account), amount, reason)
        return true
    end
    return p.Functions.AddMoney(account, amount, reason) and true or false
end
