local config = require 'config'

local KINDS = { 'service', 'boss', 'stash', 'shop', 'garage', 'wardrobe' }
local KIND_ICON = {
    service = 'clipboard-check', boss = 'briefcase', stash = 'box-archive',
    shop = 'toolbox', garage = 'warehouse', wardrobe = 'shirt',
}

local zones = {}
local currentPoints = {}

local function xyz(p)
    return vec3(p.x, p.y, p.z)
end

local function playerJob()
    return QBX.PlayerData and QBX.PlayerData.job
end

local function onDuty()
    local job = playerJob()
    return job ~= nil and job.onduty == true
end

local function isBoss()
    local job = playerJob()
    return job ~= nil and job.isboss == true
end

local function needsDutyOk()
    return not config.requireDutyForStash or onDuty()
end

local function notify(key, kind, ...)
    lib.notify({ title = locale('title'), description = locale(key, ...), type = kind or 'inform' })
end

local function playerGender()
    return GetEntityModel(cache.ped) == `mp_f_freemode_01` and 'Female' or 'Male'
end

-- Garage de service -------------------------------------------------------------------------

local function openGarage(jobName, index)
    local spot = currentPoints[jobName] and currentPoints[jobName].garage and currentPoints[jobName].garage[index]
    if not spot then return end

    local job = playerJob()
    local grade = job and job.grade and job.grade.level or 0
    local options, models = {}, {}

    for _, v in ipairs(config.vehicles[jobName] or {}) do
        if (v.grade or 0) <= grade then
            options[#options + 1] = { label = v.label, icon = 'car' }
            models[#options] = v.model
        end
    end

    if #options == 0 then return notify('no_vehicle_available', 'error') end

    lib.registerMenu({
        id = 'aip_service_garage',
        title = locale('garage_title'),
        position = 'top-left',
        options = options,
    }, function(selected)
        if IsAnyVehicleNearPoint(spot.x, spot.y, spot.z, 3.0) then
            return notify('spot_occupied', 'error')
        end
        TriggerServerEvent('aip_service:server:spawnVehicle', jobName, index, models[selected])
    end)
    lib.showMenu('aip_service_garage')
end

local function isNearOwnGarage(jobName, coords)
    for _, spot in ipairs((currentPoints[jobName] and currentPoints[jobName].garage) or {}) do
        if #(coords - xyz(spot)) <= config.garageStoreDistance then return true end
    end
    return false
end

exports.ox_target:addGlobalVehicle({
    {
        name = 'aip_service_store_vehicle',
        icon = 'fa-solid fa-square-parking',
        label = locale('store_vehicle'),
        distance = 3.0,
        canInteract = function(entity)
            local jobName = Entity(entity).state.aipServiceJob
            local job = playerJob()
            return jobName ~= nil and job ~= nil and job.name == jobName and isNearOwnGarage(jobName, GetEntityCoords(entity))
        end,
        onSelect = function(data)
            TriggerServerEvent('aip_service:server:storeVehicle', NetworkGetNetworkIdFromEntity(data.entity))
        end,
    },
})

-- Vestiaire ---------------------------------------------------------------------------------

local function openWardrobe()
    local outfits = lib.callback.await('aip_service:getOutfits', false, playerGender()) or {}
    if #outfits > 0 then
        -- Tenues créées en jeu (/pointservice) : menu de tenues d'illenium-appearance (avec « Tenue civile »)
        TriggerEvent('illenium-appearance:client:openJobOutfitsMenu', outfits)
    else
        -- Sinon, tenues prévues par illenium-appearance pour ce métier (police, EMS, immobilier...)
        TriggerEvent('illenium-apearance:client:outfitsCommand', true)
    end
end

-- Points ox_target -------------------------------------------------------------------------

local function clearZones()
    for i = 1, #zones do
        exports.ox_target:removeZone(zones[i])
    end
    zones = {}
end

local function addZone(coords, options, radius)
    zones[#zones + 1] = exports.ox_target:addSphereZone({
        coords = xyz(coords),
        radius = radius or config.radius,
        debug = false,
        options = options,
    })
end

local function optionsFor(kind, job, index)
    local id = ('%s_%s_%d'):format(kind, job, index)
    local base = { groups = { [job] = 0 }, distance = 2.5 }

    local function option(fields)
        for k, v in pairs(base) do if fields[k] == nil then fields[k] = v end end
        return fields
    end

    if kind == 'service' then
        return {
            option({ name = 'aip_duty_on_' .. id, icon = 'fa-solid fa-clipboard-check', label = locale('duty_on'),
                canInteract = function() return not onDuty() end, onSelect = function() TriggerServerEvent('QBCore:ToggleDuty') end }),
            option({ name = 'aip_duty_off_' .. id, icon = 'fa-solid fa-clipboard', label = locale('duty_off'),
                canInteract = onDuty, onSelect = function() TriggerServerEvent('QBCore:ToggleDuty') end }),
        }
    elseif kind == 'boss' then
        return { option({ name = 'aip_' .. id, icon = 'fa-solid fa-briefcase', label = locale('boss_menu'),
            canInteract = isBoss, onSelect = function() exports.qbx_management:OpenBossMenu('job') end }) }
    elseif kind == 'stash' then
        return { option({ name = 'aip_' .. id, icon = 'fa-solid fa-box-archive', label = locale('stash_target'),
            canInteract = needsDutyOk, onSelect = function() exports.ox_inventory:openInventory('stash', 'aip_coffre_' .. job) end }) }
    elseif kind == 'shop' then
        return { option({ name = 'aip_' .. id, icon = 'fa-solid fa-toolbox', label = locale('shop_target'),
            canInteract = needsDutyOk, onSelect = function() exports.ox_inventory:openInventory('shop', { type = 'aip_fournitures_' .. job }) end }) }
    elseif kind == 'garage' then
        return { option({ name = 'aip_' .. id, icon = 'fa-solid fa-warehouse', label = locale('garage_target'),
            canInteract = needsDutyOk, onSelect = function() openGarage(job, index) end }) }
    elseif kind == 'wardrobe' then
        return { option({ name = 'aip_' .. id, icon = 'fa-solid fa-shirt', label = locale('wardrobe_target'),
            onSelect = openWardrobe }) }
    end
end

local function build(points)
    clearZones()
    currentPoints = type(points) == 'table' and points or {}

    for job, entry in pairs(currentPoints) do
        for _, kind in ipairs(KINDS) do
            local list = entry[kind] or {}
            for i = 1, #list do
                addZone(list[i], optionsFor(kind, job, i), kind == 'garage' and 2.5 or nil)
            end
        end
    end
end

CreateThread(function()
    build(lib.callback.await('aip_service:getPoints', false))
end)

RegisterNetEvent('aip_service:client:refresh', build)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    clearZones()
    exports.ox_target:removeGlobalVehicle('aip_service_store_vehicle')
end)

-- Menu admin (/pointservice) : on peut se déplacer pendant qu'il est ouvert -------------

local openJobsMenu, openJobMenu

local function pointInFront()
    local c = GetOffsetFromEntityInWorldCoords(cache.ped, 0.0, 0.8, -0.2)
    return vec3(c.x, c.y, c.z)
end

-- Garage : le véhicule apparaîtra exactement là où se tient l'admin, dans la direction où il regarde
local function parkingSpot()
    local c = GetEntityCoords(cache.ped)
    return vec4(c.x, c.y, c.z, GetEntityHeading(cache.ped))
end

local OUTFIT_COMPONENTS = {
    mask = 1, arms = 3, pants = 4, bag = 5, shoes = 6, accessory = 7,
    ['t-shirt'] = 8, vest = 9, decals = 10, torso2 = 11,
}
local OUTFIT_PROPS = { hat = 0, glass = 1, ear = 2 }

local function currentOutfitData()
    local data = {}
    for name, id in pairs(OUTFIT_COMPONENTS) do
        data[name] = { item = GetPedDrawableVariation(cache.ped, id), texture = GetPedTextureVariation(cache.ped, id) }
    end
    for name, id in pairs(OUTFIT_PROPS) do
        data[name] = { item = GetPedPropIndex(cache.ped, id), texture = GetPedPropTextureIndex(cache.ped, id) }
    end
    return data
end

local function saveCurrentOutfit(job)
    local input = lib.inputDialog(locale('outfit_dialog_title'), {
        { type = 'input', label = locale('outfit_name'), required = true, max = 40, default = job.label },
        { type = 'select', label = locale('outfit_grade'), options = job.grades, default = job.grades[1] and job.grades[1].value or '0', required = true },
    })
    if not input then return end
    TriggerServerEvent('aip_service:server:saveOutfit', job.name, {
        name = input[1],
        grade = tonumber(input[2]) or 0,
        gender = playerGender(),
        outfitData = currentOutfitData(),
    })
end

local ADD_DESC = {
    service = 'add_desc', boss = 'add_boss_desc', stash = 'add_stash_desc', shop = 'add_shop_desc',
    garage = 'add_garage_desc', wardrobe = 'add_wardrobe_desc',
}
local POINT_LABEL = {
    service = 'service_label', boss = 'boss_label', stash = 'stash_label_point', shop = 'shop_label_point',
    garage = 'garage_label_point', wardrobe = 'wardrobe_label_point',
}

local function reopen(job, jobs)
    SetTimeout(400, function() openJobMenu(job, jobs) end)
end

openJobMenu = function(job, jobs)
    local entry = currentPoints[job.name] or {}
    local here = GetEntityCoords(cache.ped)
    local jobOutfits = lib.callback.await('aip_service:getJobOutfits', false, job.name) or {}
    local options = {}

    for _, kind in ipairs(KINDS) do
        if (kind ~= 'shop' or job.hasShop) and (kind ~= 'garage' or job.hasGarage) then
            options[#options + 1] = {
                label = locale('add_' .. kind),
                description = locale(ADD_DESC[kind]),
                icon = 'plus',
                args = { action = 'add', kind = kind },
            }
        end
    end

    options[#options + 1] = {
        label = locale('save_outfit'),
        description = locale('save_outfit_desc'),
        icon = 'shirt',
        args = { action = 'outfit' },
    }

    for _, kind in ipairs(KINDS) do
        local list = entry[kind] or {}
        for i = 1, #list do
            options[#options + 1] = {
                label = locale(POINT_LABEL[kind], i, math.floor(#(here - xyz(list[i])))),
                icon = KIND_ICON[kind],
                values = { locale('teleport'), locale('delete') },
                args = { action = 'point', kind = kind, index = i },
            }
        end
    end

    for i, o in ipairs(jobOutfits) do
        options[#options + 1] = {
            label = locale('outfit_label', o.name, o.gender == 'Female' and locale('female') or locale('male'), o.grade or 0),
            icon = 'shirt',
            values = { locale('delete') },
            args = { action = 'deleteOutfit', index = i },
        }
    end

    options[#options + 1] = { label = locale('back'), icon = 'arrow-left', args = { action = 'back' } }

    lib.registerMenu({
        id = 'aip_service_job',
        title = job.label,
        position = 'top-left',
        options = options,
    }, function(_, scrollIndex, args)
        if args.action == 'add' then
            local coords = args.kind == 'garage' and parkingSpot() or pointInFront()
            TriggerServerEvent('aip_service:server:addPoint', job.name, args.kind, coords)
        elseif args.action == 'outfit' then
            saveCurrentOutfit(job)
        elseif args.action == 'deleteOutfit' then
            TriggerServerEvent('aip_service:server:deleteOutfit', job.name, args.index)
        elseif args.action == 'point' then
            local target = (entry[args.kind] or {})[args.index]
            if scrollIndex == 2 then
                TriggerServerEvent('aip_service:server:removePoint', job.name, args.kind, args.index)
            elseif target then
                SetEntityCoords(cache.ped, target.x, target.y, target.z - 0.8, false, false, false, false)
            end
        elseif args.action == 'back' then
            local refreshed = lib.callback.await('aip_service:getJobList', false)
            return openJobsMenu(refreshed or jobs)
        end

        reopen(job, jobs)
    end)
    lib.showMenu('aip_service_job')
end

openJobsMenu = function(jobs)
    local options = {}
    for i = 1, #jobs do
        local j = jobs[i]
        options[i] = {
            label = j.label,
            description = locale('job_desc', j.name, j.service, j.boss, j.stash, j.wardrobe, j.outfits,
                j.hasGarage and j.garage or '-', j.hasShop and j.shop or '-'),
            icon = 'briefcase',
            args = { job = j },
        }
    end

    lib.registerMenu({
        id = 'aip_service_jobs',
        title = locale('menu_title'),
        position = 'top-left',
        options = options,
    }, function(_, _, args)
        openJobMenu(args.job, jobs)
    end)
    lib.showMenu('aip_service_jobs')
end

RegisterNetEvent('aip_service:client:adminMenu', function(jobs, jobName)
    if jobName then
        for i = 1, #jobs do
            if jobs[i].name == jobName then return openJobMenu(jobs[i], jobs) end
        end
    end
    openJobsMenu(jobs)
end)
