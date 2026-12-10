local config = require 'config'

local busy = false
local HOOD = 4

local function notify(key, kind, ...)
    lib.notify({ title = locale('title'), description = locale(key, ...), type = kind or 'inform' })
end

local function isMechanic()
    local job = QBX.PlayerData and QBX.PlayerData.job
    return job ~= nil and (job.type == 'mechanic' or job.name == 'mechanic')
end

local function needsRepair(vehicle, kit)
    local engine = GetVehicleEngineHealth(vehicle)
    if kit.full then
        return engine < 999.0
            or GetVehicleBodyHealth(vehicle) < 999.0
            or GetVehiclePetrolTankHealth(vehicle) < 999.0
            or IsVehicleDamaged(vehicle)
    end
    return engine < (kit.engineTarget * 10.0) - 1.0
end

-- Demande le contrôle réseau du véhicule pour que la réparation soit visible par tous
local function takeControl(vehicle)
    local timeout = GetGameTimer() + 1500
    while not NetworkHasControlOfEntity(vehicle) do
        if GetGameTimer() > timeout then return false end
        NetworkRequestControlOfEntity(vehicle)
        Wait(50)
    end
    return true
end

local function applyRepair(vehicle, kit)
    local fuel = GetVehicleFuelLevel(vehicle)

    if kit.full then
        SetVehicleFixed(vehicle)
        SetVehicleDeformationFixed(vehicle)
        SetVehicleEngineHealth(vehicle, 1000.0)
        SetVehicleBodyHealth(vehicle, 1000.0)
        SetVehiclePetrolTankHealth(vehicle, 1000.0)
    else
        local target = kit.engineTarget * 10.0
        if GetVehicleEngineHealth(vehicle) < target then
            SetVehicleEngineHealth(vehicle, target)
        end
        if GetVehiclePetrolTankHealth(vehicle) < target then
            SetVehiclePetrolTankHealth(vehicle, target)
        end
    end

    SetVehicleFuelLevel(vehicle, fuel)
    SetVehicleUndriveable(vehicle, false)
end

local function repair(kitType)
    local kit = config.kits[kitType]
    if not kit or busy then return false end

    if cache.vehicle then
        notify('in_vehicle', 'error')
        return false
    end

    local vehicle = lib.getClosestVehicle(GetEntityCoords(cache.ped), config.maxDistance, false)
    if not vehicle then
        notify('no_vehicle', 'error')
        return false
    end

    if not needsRepair(vehicle, kit) then
        notify(kit.full and 'no_need_advanced' or 'no_need_basic', 'inform')
        return false
    end

    if not takeControl(vehicle) then
        notify('no_control', 'error')
        return false
    end

    busy = true

    TaskTurnPedToFaceEntity(cache.ped, vehicle, 1000)
    Wait(1000)

    local hasHood = GetIsDoorValid(vehicle, HOOD)
    if hasHood then SetVehicleDoorOpen(vehicle, HOOD, false, false) end

    local duration = kit.duration
    if isMechanic() then duration = math.floor(duration * config.mechanicSpeedMultiplier) end

    local completed = lib.progressCircle({
        duration = duration,
        label = locale(kit.full and 'progress_advanced' or 'progress_basic'),
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
    })

    if hasHood and DoesEntityExist(vehicle) then SetVehicleDoorShut(vehicle, HOOD, false) end

    local success = false
    if not completed then
        notify('cancelled', 'error')
    elseif not DoesEntityExist(vehicle)
        or #(GetEntityCoords(cache.ped) - GetEntityCoords(vehicle)) > config.maxDistance + 1.5 then
        notify('too_far', 'error')
    elseif not takeControl(vehicle) then
        notify('no_control', 'error')
    else
        applyRepair(vehicle, kit)
        success = true
        if kit.full then
            notify('done_advanced', 'success')
        else
            notify('done_basic', 'success', kit.engineTarget)
        end
    end

    busy = false
    return success
end

lib.callback.register('aip_reparation:repair', repair)

-- Comptoir de fournitures des mécaniciens ---------------------------------------

if config.shop.enabled then
    exports.ox_target:addSphereZone({
        coords = config.shop.coords,
        radius = config.shop.radius,
        debug = false,
        options = {
            {
                name = 'aip_reparation_shop',
                icon = 'fa-solid fa-toolbox',
                label = locale('shop_target'),
                groups = config.shop.groups,
                distance = 2.0,
                onSelect = function()
                    exports.ox_inventory:openInventory('shop', { type = 'aip_fournitures_meca' })
                end,
            },
        },
    })
end
