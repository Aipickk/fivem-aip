-- ============================================================================================
--  EN: Server bridge. Open file: adapt it if your server uses other scripts (framework, keys...).
--  FR : Pont serveur. Fichier ouvert : adaptez-le si votre serveur utilise d'autres scripts (framework, clés...).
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

if fw == 'none' then
    print(('^1[%s] %s^0'):format(RES, locale('console_no_framework')))
end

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

-- Returns { name, grade (number), onDuty (boolean) } or nil
function Bridge.getJob(src)
    local player = getPlayer(src)
    if not player then return nil end
    if fw == 'esx' then
        local job = player.getJob()
        if not job then return nil end
        return { name = job.name, grade = tonumber(job.grade) or 0, onDuty = job.onDuty ~= false }
    end
    local job = player.PlayerData.job
    if not job then return nil end
    return { name = job.name, grade = job.grade and tonumber(job.grade.level) or 0, onDuty = job.onduty == true }
end

function Bridge.setDuty(src, state)
    if not Bridge.hasDuty then return false end
    local player = getPlayer(src)
    if not player then return false end
    player.Functions.SetJobDuty(state)
    if fw == 'qb' then TriggerClientEvent('QBCore:Client:SetDuty', src, state) end
    return true
end

function Bridge.getIdentifier(src)
    local player = getPlayer(src)
    if not player then return nil end
    if fw == 'esx' then return player.identifier end
    return player.PlayerData.citizenid
end

-- account: 'bank' or 'cash'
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

-- Creates the job if it does not exist yet (Qbox / QBCore). ESX: install/esx.sql
function Bridge.ensureJob(job)
    if fw == 'qbx' then
        local ok, jobs = pcall(function() return exports.qbx_core:GetJobs() end)
        if ok and type(jobs) == 'table' and jobs[job.name] then return end
        local grades = {}
        for level, g in pairs(job.grades) do
            grades[tonumber(level)] = { name = g.name, payment = g.payment, isboss = g.isboss }
        end
        local created = pcall(function()
            exports.qbx_core:CreateJobs({
                [job.name] = { label = job.label, defaultDuty = job.defaultDuty, offDutyPay = job.offDutyPay, grades = grades },
            })
        end)
        print(('^2[%s] %s^0'):format(RES, locale(created and 'console_job_created' or 'console_job_failed', job.name)))
    elseif fw == 'qb' then
        if qb().Shared.Jobs[job.name] then return end
        local grades = {}
        for level, g in pairs(job.grades) do
            grades[tostring(level)] = { name = g.name, payment = g.payment, isboss = g.isboss }
        end
        local created = pcall(function()
            exports['qb-core']:AddJob(job.name, {
                label = job.label, defaultDuty = job.defaultDuty, offDutyPay = job.offDutyPay, grades = grades,
            })
        end)
        print(('^2[%s] %s^0'):format(RES, locale(created and 'console_job_created' or 'console_job_failed', job.name)))
    elseif fw == 'esx' then
        local ok, jobs = pcall(function() return esx().GetJobs() end)
        if ok and type(jobs) == 'table' and not jobs[job.name] then
            print(('^3[%s] %s^0'):format(RES, locale('console_job_esx', job.name)))
        end
    end
end

-- Vehicle keys ------------------------------------------------------------------------------

local keys = Config.Van.keys
if keys == 'auto' then
    if GetResourceState('qbx_vehiclekeys') ~= 'missing' then keys = 'qbx_vehiclekeys'
    elseif GetResourceState('qb-vehiclekeys') ~= 'missing' then keys = 'qb-vehiclekeys'
    else keys = 'none' end
end

function Bridge.giveKeys(src, vehicle, plate)
    if keys == 'qbx_vehiclekeys' then
        pcall(function() exports.qbx_vehiclekeys:GiveKeys(src, vehicle) end)
    elseif keys == 'qb-vehiclekeys' then
        TriggerClientEvent('vehiclekeys:client:SetOwner', src, plate)
    end
    -- EN: other key script? add it here / FR : autre script de clés ? ajoutez-le ici
end

-- Notifications -----------------------------------------------------------------------------

function Bridge.notify(src, text, kind)
    TriggerClientEvent('ox_lib:notify', src, { title = locale('title'), description = text, type = kind or 'inform' })
end
