-- ============================================================================================
--  aip_livraison - Client : menu admin (ne bloque pas le personnage / never blocks the player)
-- ============================================================================================
local D = Delivery

RegisterNetEvent('aip_livraison:client:admin', function(piles, addresses)
    piles, addresses = piles or {}, addresses or {}
    local actions, options = {}, {}

    local function add(option, action)
        options[#options + 1] = option
        actions[#options] = action
    end

    add({ label = locale('admin_add_pile'), description = locale('admin_add_pile_desc'), icon = 'boxes-stacked' }, { kind = 'addPile' })
    for i, p in ipairs(piles) do
        add({ label = locale('admin_pile', i, p.depot, D.streetName(p.coords)), values = { locale('admin_goto'), locale('admin_delete') }, icon = 'box' },
            { kind = 'pile', index = i, coords = p.coords })
    end
    add({ label = locale('admin_reset_piles'), description = locale('admin_reset_desc'), icon = 'rotate-left' }, { kind = 'resetPiles' })
    add({ label = locale('admin_add'), description = locale('admin_add_desc'), icon = 'plus' }, { kind = 'addAddress' })
    for i, c in ipairs(addresses) do
        add({ label = locale('admin_address', i, D.streetName(c)), values = { locale('admin_goto'), locale('admin_delete') }, icon = 'house' },
            { kind = 'address', index = i, coords = c })
    end
    add({ label = locale('admin_reset_addresses'), description = locale('admin_reset_desc'), icon = 'rotate-left' }, { kind = 'resetAddresses' })

    lib.registerMenu({
        id = 'aip_livraison_admin',
        title = locale('admin_title', #piles, #addresses),
        position = 'top-left',
        options = options,
    }, function(selected, scrollIndex)
        local action = actions[selected]
        if not action then return end
        local ped = cache.ped

        if action.kind == 'addPile' then
            -- EN: placed 1.5 m in front, facing the admin / FR : posée 1,5 m devant soi, tournée vers soi
            local c = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.5, 0.0)
            return TriggerServerEvent('aip_livraison:admin:addPile', vec4(c.x, c.y, c.z, (GetEntityHeading(ped) + 180.0) % 360.0))
        elseif action.kind == 'addAddress' then
            local c = GetEntityCoords(ped)
            return TriggerServerEvent('aip_livraison:admin:addAddress', vec3(c.x, c.y, c.z))
        elseif action.kind == 'resetPiles' then
            return TriggerServerEvent('aip_livraison:admin:resetPiles')
        elseif action.kind == 'resetAddresses' then
            return TriggerServerEvent('aip_livraison:admin:resetAddresses')
        end

        if scrollIndex == 2 then
            TriggerServerEvent(action.kind == 'pile' and 'aip_livraison:admin:removePile' or 'aip_livraison:admin:removeAddress', action.index)
        else
            local c = action.coords
            local offset = action.kind == 'pile' and 1.5 or 0.0
            SetEntityCoords(ped, c.x + offset, c.y, c.z - 0.9, false, false, false, false)
            lib.showMenu('aip_livraison_admin', selected)
        end
    end)
    lib.showMenu('aip_livraison_admin')
end)
