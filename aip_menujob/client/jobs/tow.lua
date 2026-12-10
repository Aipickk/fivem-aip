-- Actions du menu F6 pour le dépannage (script qbx_towjob)

-- [Aipickk] Dépanneuses à crochet (towtruck / towtruck2) : accrocher ou décrocher le véhicule derrière soi.
-- Le plateau (flatbed) garde le fonctionnement de qbx_towjob (même chose que la commande /tow).
local hookTrucks = {
    [`towtruck`] = true,
    [`towtruck2`] = true,
}

local function takeControl(entity)
    local timeout = GetGameTimer() + 2000
    NetworkRequestControlOfEntity(entity)
    while not NetworkHasControlOfEntity(entity) and GetGameTimer() < timeout do
        Wait(50)
        NetworkRequestControlOfEntity(entity)
    end
    return NetworkHasControlOfEntity(entity)
end

---Véhicule le plus proche de l'arrière de la dépanneuse (jusqu'à 6 m)
local function vehicleBehind(truck)
    local rear = GetOffsetFromEntityInWorldCoords(truck, 0.0, -5.0, 0.0)
    local best, bestDist
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        if veh ~= truck then
            local dist = #(GetEntityCoords(veh) - rear)
            if dist < 6.0 and (not bestDist or dist < bestDist) then
                best, bestDist = veh, dist
            end
        end
    end
    return best
end

local function isEmpty(vehicle)
    for seat = -1, 6 do
        if GetPedInVehicleSeat(vehicle, seat) ~= 0 then return false end
    end
    return true
end

local function hookTow(truck)
    if GetPedInVehicleSeat(truck, -1) ~= cache.ped then
        return JobMenu.notify('tow_need_truck', 'error')
    end

    -- Déjà un véhicule accroché : on le décroche
    local attached = GetEntityAttachedToTowTruck(truck)
    if attached and attached ~= 0 and DoesEntityExist(attached) then
        takeControl(attached)
        DetachVehicleFromTowTruck(truck, attached)
        return JobMenu.notify('hook_released', 'success')
    end

    local target = vehicleBehind(truck)
    if not target then
        return JobMenu.notify('hook_none', 'error')
    end
    if not isEmpty(target) then
        return JobMenu.notify('vehicle_occupied', 'error')
    end
    if not takeControl(target) then
        return JobMenu.notify('no_control', 'error')
    end

    -- On accroche par le côté du véhicule qui fait face à la dépanneuse
    local truckRear = GetOffsetFromEntityInWorldCoords(truck, 0.0, -3.0, 0.0)
    local targetFront = GetOffsetFromEntityInWorldCoords(target, 0.0, 2.0, 0.0)
    local targetBack = GetOffsetFromEntityInWorldCoords(target, 0.0, -2.0, 0.0)
    local byRear = #(targetBack - truckRear) < #(targetFront - truckRear)

    AttachVehicleToTowTruck(truck, target, byRear, 0.0, 0.0, 0.0)
    JobMenu.notify('hook_attached', 'success')
end

-- Remorquer / décharger : plateau (comme /tow) ou dépanneuse à crochet
function JobMenu.towOption()
    return {
        title = locale('tow_vehicle'),
        description = locale('tow_vehicle_desc'),
        icon = 'truck-ramp-box',
        onSelect = function()
            local vehicle = cache.vehicle
            if not vehicle then
                return JobMenu.notify('tow_need_truck', 'error')
            end
            if hookTrucks[GetEntityModel(vehicle)] then
                return hookTow(vehicle)
            end
            TriggerEvent('qb-tow:client:TowVehicle')
        end,
    }
end

JobMenu.register('tow', function()
    return {
        {
            title = locale('tow_missions'),
            description = locale('tow_missions_desc'),
            icon = 'route',
            onSelect = function()
                TriggerEvent('jobs:client:ToggleNpc')
            end,
        },
        JobMenu.towOption(),
    }
end)
