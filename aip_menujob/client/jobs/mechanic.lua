-- Actions du menu F6 pour les mécaniciens (tous les métiers de type 'mechanic')

local cfg = JobMenu.config.mechanic

local function closestVehicle()
    if cache.vehicle then
        JobMenu.notify('get_out', 'error')
        return nil
    end
    local vehicle = lib.getClosestVehicle(GetEntityCoords(cache.ped), cfg.maxDistance, false)
    if not vehicle then
        JobMenu.notify('no_vehicle', 'error')
    end
    return vehicle
end

local function takeControl(vehicle)
    local timeout = GetGameTimer() + 1500
    while not NetworkHasControlOfEntity(vehicle) do
        if GetGameTimer() > timeout then return false end
        NetworkRequestControlOfEntity(vehicle)
        Wait(50)
    end
    return true
end

local function cleanVehicle()
    local vehicle = closestVehicle()
    if not vehicle then return end

    TaskTurnPedToFaceEntity(cache.ped, vehicle, 1000)
    Wait(1000)

    local done = lib.progressCircle({
        duration = cfg.cleanDuration,
        label = locale('cleaning'),
        position = 'bottom',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { scenario = 'WORLD_HUMAN_MAID_CLEAN' },
    })
    ClearPedTasks(cache.ped)

    if not done then return JobMenu.notify('cancelled', 'error') end
    if not DoesEntityExist(vehicle) or not takeControl(vehicle) then
        return JobMenu.notify('no_control', 'error')
    end

    SetVehicleDirtLevel(vehicle, 0.0)
    WashDecalsFromVehicle(vehicle, 1.0)
    JobMenu.notify('cleaned', 'success')
end

local function impoundVehicle()
    local vehicle = closestVehicle()
    if not vehicle then return end

    for seat = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if not IsVehicleSeatFree(vehicle, seat) then
            return JobMenu.notify('vehicle_occupied', 'error')
        end
    end

    local confirm = lib.alertDialog({
        header = locale('impound_title'),
        content = locale('impound_confirm'),
        centered = true,
        cancel = true,
        labels = { confirm = locale('impound_yes'), cancel = locale('impound_no') },
    })
    if confirm ~= 'confirm' then return end

    local done = lib.progressCircle({
        duration = cfg.impoundDuration,
        label = locale('impounding'),
        position = 'bottom',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { scenario = 'WORLD_HUMAN_CLIPBOARD' },
    })
    ClearPedTasks(cache.ped)

    if not done then return JobMenu.notify('cancelled', 'error') end
    if not DoesEntityExist(vehicle) then return end

    TriggerServerEvent('aip_menujob:server:impound', NetworkGetNetworkIdFromEntity(vehicle))
end

JobMenu.register('mechanic', function()
    return {
        {
            title = locale('repair_basic'),
            description = locale('repair_basic_desc'),
            icon = 'wrench',
            onSelect = function()
                TriggerServerEvent('aip_reparation:server:useKit', 'basic')
            end,
        },
        {
            title = locale('repair_advanced'),
            description = locale('repair_advanced_desc'),
            icon = 'screwdriver-wrench',
            onSelect = function()
                TriggerServerEvent('aip_reparation:server:useKit', 'advanced')
            end,
        },
        {
            title = locale('clean'),
            description = locale('clean_desc'),
            icon = 'soap',
            onSelect = cleanVehicle,
        },
        {
            title = locale('impound'),
            description = locale('impound_desc'),
            icon = 'truck-pickup',
            onSelect = impoundVehicle,
        },
        JobMenu.towOption(),
    }
end)
