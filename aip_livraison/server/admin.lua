-- ============================================================================================
--  aip_livraison - Admin (piles de colis et adresses / parcel piles and addresses)
-- ============================================================================================
local function isAdmin(src) return IsPlayerAceAllowed(src, 'command.' .. Config.Admin.command) end

local function sendMenu(src)
    TriggerClientEvent('aip_livraison:client:admin', src, Piles, Addresses)
end

local function near(src, c)
    return #(GetEntityCoords(GetPlayerPed(src)) - vec3(c.x, c.y, c.z)) <= Config.Distances.admin
end

local function notify(src, key, kind, ...)
    Bridge.notify(src, locale(key, ...), kind)
end

lib.addCommand(Config.Admin.command, { help = locale('cmd_help'), restricted = Config.Admin.ace }, function(src)
    if src > 0 then sendMenu(src) end
end)

RegisterNetEvent('aip_livraison:admin:addPile', function(c)
    local src = source
    if not isAdmin(src) or type(c) ~= 'vector4' or not near(src, c) then return end
    local depot = DepotAt(vec3(c.x, c.y, c.z))
    if not depot then notify(src, 'pile_no_depot', 'error') return end
    Piles[#Piles + 1] = { coords = c, depot = depot.id }
    SavePiles()
    BroadcastPiles()
    notify(src, 'pile_added', 'success', #Piles, depot.id)
    sendMenu(src)
end)

RegisterNetEvent('aip_livraison:admin:removePile', function(index)
    local src = source
    index = tonumber(index)
    if not isAdmin(src) or not index or not Piles[index] then return end
    table.remove(Piles, index)
    SavePiles()
    BroadcastPiles()
    notify(src, 'pile_removed', 'success')
    sendMenu(src)
end)

RegisterNetEvent('aip_livraison:admin:resetPiles', function()
    local src = source
    if not isAdmin(src) then return end
    ResetPiles()
    BroadcastPiles()
    notify(src, 'piles_reset', 'success', #Piles)
    sendMenu(src)
end)

RegisterNetEvent('aip_livraison:admin:addAddress', function(c)
    local src = source
    if not isAdmin(src) or type(c) ~= 'vector3' or not near(src, c) then return end
    Addresses[#Addresses + 1] = c
    SaveAddresses()
    notify(src, 'address_added', 'success', #Addresses)
    sendMenu(src)
end)

RegisterNetEvent('aip_livraison:admin:removeAddress', function(index)
    local src = source
    index = tonumber(index)
    if not isAdmin(src) or not index or not Addresses[index] then return end
    table.remove(Addresses, index)
    SaveAddresses()
    notify(src, 'address_removed', 'success')
    sendMenu(src)
end)

RegisterNetEvent('aip_livraison:admin:resetAddresses', function()
    local src = source
    if not isAdmin(src) then return end
    ResetAddresses()
    notify(src, 'addresses_reset', 'success', #Addresses)
    sendMenu(src)
end)
