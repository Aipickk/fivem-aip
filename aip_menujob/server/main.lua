local config = require 'config'

local pendingInvoices = {}

local function notify(target, key, kind, ...)
    TriggerClientEvent('ox_lib:notify', target, {
        title = locale('title'),
        description = locale(key, ...),
        type = kind or 'inform',
    })
end

local function characterName(player)
    local info = player and player.PlayerData and player.PlayerData.charinfo
    if not info then return nil end
    return ('%s %s'):format(info.firstname or '', info.lastname or '')
end

local function distanceBetween(a, b)
    return #(GetEntityCoords(GetPlayerPed(a)) - GetEntityCoords(GetPlayerPed(b)))
end

-- Noms des joueurs proches (pour choisir à qui envoyer une facture)
lib.callback.register('aip_menujob:server:getNames', function(source, ids)
    local names = {}
    if type(ids) ~= 'table' then return names end

    for i = 1, math.min(#ids, 20) do
        local id = tonumber(ids[i])
        if id and distanceBetween(source, id) <= config.invoice.distance + 2.0 then
            local name = characterName(exports.qbx_core:GetPlayer(id))
            if name then names[tostring(id)] = ('%s (%d)'):format(name, id) end
        end
    end
    return names
end)

-- Factures : le client accepte ou refuse, l'argent part de sa banque vers le compte de l'entreprise
RegisterNetEvent('aip_menujob:server:invoice', function(target, amount, reason)
    local src = source
    target = tonumber(target)
    amount = math.floor(tonumber(amount) or 0)
    reason = tostring(reason or ''):sub(1, 60)

    if not target or target == src or amount < 1 or amount > config.invoice.maxAmount or reason == '' then return end

    local sender = exports.qbx_core:GetPlayer(src)
    local customer = exports.qbx_core:GetPlayer(target)
    if not sender or not customer then return end

    local job = sender.PlayerData.job
    if not job or job.name == 'unemployed' or not job.onduty then return end

    if distanceBetween(src, target) > config.invoice.distance + 2.0 then
        return notify(src, 'too_far', 'error')
    end

    if pendingInvoices[target] then
        return notify(src, 'invoice_pending', 'error')
    end

    pendingInvoices[target] = true
    notify(src, 'invoice_sent', 'inform', amount, characterName(customer) or target)

    local accepted = lib.callback.await('aip_menujob:client:invoiceRequest', target, {
        company = job.label,
        amount = amount,
        reason = reason,
    })
    pendingInvoices[target] = nil

    if not accepted then
        return notify(src, 'invoice_refused', 'error', amount)
    end

    customer = exports.qbx_core:GetPlayer(target)
    if not customer then return end

    if not customer.Functions.RemoveMoney('bank', amount, ('Facture %s : %s'):format(job.label, reason)) then
        notify(target, 'invoice_no_money', 'error')
        return notify(src, 'invoice_customer_no_money', 'error')
    end

    exports['Renewed-Banking']:addAccountMoney(job.name, amount)
    notify(target, 'invoice_paid_customer', 'success', amount, job.label)
    notify(src, 'invoice_paid_sender', 'success', amount)
end)

AddEventHandler('playerDropped', function()
    pendingInvoices[source] = nil
end)

-- Mise en fourrière (mécaniciens en service)
RegisterNetEvent('aip_menujob:server:impound', function(netId)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    local job = player and player.PlayerData.job
    if not job or job.type ~= 'mechanic' or not job.onduty then return end

    local vehicle = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(vehicle)) > config.mechanic.maxDistance + 2.0 then
        return notify(src, 'too_far', 'error')
    end

    for seat = -1, 6 do
        if GetPedInVehicleSeat(vehicle, seat) ~= 0 then
            return notify(src, 'vehicle_occupied', 'error')
        end
    end

    DeleteEntity(vehicle)
    notify(src, 'impounded', 'success')
end)
