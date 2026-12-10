-- ============================================================================================
--  aip_livraison - Client : dépôts (employé, blips, piles) / depots (clerk, blips, piles)
-- ============================================================================================
local D = Delivery
local depotBlips, pileObjects, pileZones, clerkZones, clerkPoints = {}, {}, {}, {}, {}

-- Employé / Clerk ---------------------------------------------------------------------------
local function clerkOptions()
    local dist = Config.Distances.target
    local opts = {}
    if Config.Job.required and Config.Job.dutyAtDepot and Bridge.hasDuty then
        opts[#opts + 1] = {
            name = 'aip_livraison_duty_on', icon = 'fa-solid fa-id-card', label = locale('clerk_duty_on'), distance = dist,
            canInteract = function() local j = Bridge.getJob() return j ~= nil and j.name == Config.Job.name and not j.onDuty end,
            onSelect = function() lib.callback.await('aip_livraison:setDuty', false, true) end,
        }
        opts[#opts + 1] = {
            name = 'aip_livraison_duty_off', icon = 'fa-solid fa-id-card', label = locale('clerk_duty_off'), distance = dist,
            canInteract = function() local j = Bridge.getJob() return j ~= nil and j.name == Config.Job.name and j.onDuty end,
            onSelect = function()
                if lib.callback.await('aip_livraison:setDuty', false, false) and D.round then D.endRound() end
            end,
        }
    end
    local deposit = Config.Van.deposit or 0
    for i, van in ipairs(Config.Van.models) do
        local label = locale('clerk_van', van.label)
        if deposit > 0 then label = ('%s (%s)'):format(label, locale('deposit_label', FormatMoney(deposit))) end
        opts[#opts + 1] = {
            name = 'aip_livraison_van_' .. i, icon = 'fa-solid fa-truck', label = label, distance = dist,
            canInteract = function() return D.canWork() and not D.hasVan() end,
            onSelect = function() D.spawnVan(i) end,
        }
    end
    opts[#opts + 1] = {
        name = 'aip_livraison_load', icon = 'fa-solid fa-truck-ramp-box', label = locale('clerk_load'), distance = dist,
        canInteract = function() return D.canWork() and D.round == nil end,
        onSelect = function() D.startRound() end,
    }
    opts[#opts + 1] = {
        name = 'aip_livraison_route', icon = 'fa-solid fa-route', label = locale('clerk_route'), distance = dist,
        canInteract = function() return D.round ~= nil and not D.isLoading() end,
        onSelect = function() D.showRoute() end,
    }
    opts[#opts + 1] = {
        name = 'aip_livraison_cancel', icon = 'fa-solid fa-xmark', label = locale('clerk_cancel'), distance = dist,
        canInteract = function() return D.round ~= nil end,
        onSelect = function() D.cancelRound(false) end,
    }
    return opts
end

local function createClerks()
    local options = clerkOptions()
    for _, depot in ipairs(Config.Depots) do
        local c = depot.clerk and depot.clerk.coords
        if c then
            if depot.clerk.model then
                local point = lib.points.new({ coords = vec3(c.x, c.y, c.z), distance = 60.0 })
                function point:onEnter()
                    local model = joaat(depot.clerk.model)
                    if not IsModelInCdimage(model) then
                        print(('^1[%s] %s^0'):format(RES, locale('console_model_missing', depot.clerk.model)))
                        return
                    end
                    lib.requestModel(model)
                    local ped = CreatePed(4, model, c.x, c.y, c.z - 1.0, c.w or 0.0, false, true)
                    SetModelAsNoLongerNeeded(model)
                    FreezeEntityPosition(ped, true)
                    SetEntityInvincible(ped, true)
                    SetBlockingOfNonTemporaryEvents(ped, true)
                    if depot.clerk.scenario then TaskStartScenarioInPlace(ped, depot.clerk.scenario, 0, true) end
                    Bridge.addEntity(ped, options)
                    self.ped = ped
                end
                function point:onExit()
                    if self.ped and DoesEntityExist(self.ped) then
                        Bridge.removeEntity(self.ped, options)
                        DeleteEntity(self.ped)
                    end
                    self.ped = nil
                end
                clerkPoints[#clerkPoints + 1] = point
            else
                clerkZones[#clerkZones + 1] = Bridge.addSphere('aip_livraison_clerk_' .. depot.id, vec3(c.x, c.y, c.z), 1.2, options)
            end
        end
    end
end

-- Blips -------------------------------------------------------------------------------------
function Delivery.refreshBlips()
    for _, b in ipairs(depotBlips) do
        if DoesBlipExist(b) then RemoveBlip(b) end
    end
    depotBlips = {}
    for _, depot in ipairs(Config.Depots) do
        local b = depot.blip
        if b and b.enabled and (b.visibleTo == 'all' or (Bridge.isLoaded() and D.isJob())) then
            local blip = AddBlipForCoord(depot.coords.x, depot.coords.y, depot.coords.z)
            SetBlipSprite(blip, b.sprite)
            SetBlipColour(blip, b.colour)
            SetBlipScale(blip, b.scale)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(locale('blip_depot'))
            EndTextCommandSetBlipName(blip)
            depotBlips[#depotBlips + 1] = blip
        end
    end
end

-- Piles de colis / Parcel piles -------------------------------------------------------------
local function clearPiles()
    for _, obj in ipairs(pileObjects) do
        if DoesEntityExist(obj) then DeleteEntity(obj) end
    end
    for _, zone in ipairs(pileZones) do Bridge.removeZone(zone) end
    pileObjects, pileZones = {}, {}
end

local function buildPiles(list)
    clearPiles()
    if type(list) ~= 'table' or #list == 0 then return end
    local model = joaat(Config.PileModel)
    if not IsModelInCdimage(model) then
        print(('^3[%s] %s^0'):format(RES, locale('console_model_missing', Config.PileModel)))
        model = joaat(Config.Carry.model)
    end
    lib.requestModel(model)
    for i, p in ipairs(list) do
        local c = p.coords
        local obj = CreateObjectNoOffset(model, c.x, c.y, c.z, false, false, false)
        SetEntityHeading(obj, c.w or 0.0)
        PlaceObjectOnGroundProperly(obj)
        FreezeEntityPosition(obj, true)
        SetEntityInvincible(obj, true)
        pileObjects[#pileObjects + 1] = obj
        pileZones[#pileZones + 1] = Bridge.addSphere('aip_livraison_pile_' .. i, vec3(c.x, c.y, c.z), 1.5, {
            {
                name = 'aip_livraison_pile', icon = 'fa-solid fa-box', label = locale('target_pile'),
                distance = Config.Distances.pileTarget,
                canInteract = function() return D.isLoading() and not D.round.carrying and not cache.vehicle end,
                onSelect = function() D.takeFromPile() end,
            },
        })
    end
    SetModelAsNoLongerNeeded(model)
end

RegisterNetEvent('aip_livraison:client:piles', buildPiles)

function Delivery.refreshDepot()
    D.refreshBlips()
end

CreateThread(function()
    Bridge.waitTarget()
    createClerks()
    D.refreshBlips()
    buildPiles(lib.callback.await('aip_livraison:getPiles', false))
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    clearPiles()
    for _, zone in ipairs(clerkZones) do Bridge.removeZone(zone) end
    for _, point in ipairs(clerkPoints) do
        if point.ped and DoesEntityExist(point.ped) then DeleteEntity(point.ped) end
        point:remove()
    end
end)
