local peds, points = {}, {}
local TARGET = { { name = 'aip_receleur_talk', label = locale('talk') } }

local function notifyResult(ok, message)
    if message then Bridge.notify(message, ok and 'success' or 'error') end
end

local function progress(label)
    return lib.progressCircle({
        duration = Config.ProgressDuration, label = label, position = 'bottom', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mp_common', clip = 'givetake1_a' },
    })
end

local function confirm(header, content)
    return lib.alertDialog({ header = header, content = content, centered = true, cancel = true }) == 'confirm'
end

local function sellOne(f, item)
    local input = lib.inputDialog(item.label, {
        { type = 'number', label = locale('amount'), default = item.count, min = 1, max = item.count, required = true },
    })
    if not input or not input[1] then return end
    if not progress(locale('sell_progress')) then return end
    notifyResult(lib.callback.await('aip_receleur:server:sell', false, f.id, item.name, input[1]))
end

local function openMenu(f)
    if not IsOpenHour(GetClockHours(), f.hours) then return Bridge.notify(locale('closed'), 'error') end
    local offer = lib.callback.await('aip_receleur:server:getOffer', false, f.id)
    if not offer then return end
    if offer.error then return Bridge.notify(offer.error, 'error') end

    local options = {}
    if offer.buy then
        if #offer.items == 0 then
            options[#options + 1] = { title = locale('nothing_to_sell'), icon = 'box-open', disabled = true }
        else
            local total = 0
            for _, item in ipairs(offer.items) do
                total = total + item.price * item.count
                options[#options + 1] = {
                    title = item.label, icon = 'gem',
                    description = locale('item_desc', item.count, FormatMoney(item.price), FormatMoney(item.price * item.count)),
                    onSelect = function() sellOne(f, item) end,
                }
            end
            options[#options + 1] = {
                title = locale('sell_all'), icon = 'sack-dollar', description = locale('sell_all_desc', FormatMoney(total)),
                onSelect = function()
                    if not confirm(locale('sell_all'), locale('sell_all_confirm', FormatMoney(total))) then return end
                    if not progress(locale('sell_progress')) then return end
                    notifyResult(lib.callback.await('aip_receleur:server:sell', false, f.id, '*'))
                end,
            }
        end
    end

    local d = offer.dirty
    if offer.launder and d then
        if d.total <= 0 then
            options[#options + 1] = { title = locale('no_dirty'), icon = 'money-bill-wave', disabled = true }
        else
            local desc = locale('launder_desc', FormatMoney(d.value), FormatMoney(d.payout), d.rate .. ' %')
            if d.value < d.total then desc = desc .. '\n' .. locale('launder_capped', FormatMoney(d.value)) end
            options[#options + 1] = {
                title = locale('launder_title'), icon = 'money-bill-wave', description = desc, disabled = d.value <= 0,
                onSelect = function()
                    if not confirm(locale('launder_title'), locale('launder_confirm', FormatMoney(d.value), FormatMoney(d.payout))) then return end
                    if not progress(locale('launder_progress')) then return end
                    notifyResult(lib.callback.await('aip_receleur:server:launder', false, f.id))
                end,
            }
        end
    end

    lib.registerContext({ id = 'aip_receleur_menu', title = offer.label, options = options })
    lib.showContext('aip_receleur_menu')
end

-- Peds --------------------------------------------------------------------------------------
local function despawnPed(id)
    local ped = peds[id]
    if not ped then return end
    Bridge.removeEntity(ped, TARGET)
    if DoesEntityExist(ped) then DeleteEntity(ped) end
    peds[id] = nil
end

local function spawnPed(f)
    if peds[f.id] and DoesEntityExist(peds[f.id]) then return end
    local ok, model = pcall(lib.requestModel, f.model, 10000)
    if not ok or not model then return end
    local z = f.z - 1.0
    local found, groundZ = GetGroundZFor_3dCoord(f.x, f.y, f.z + 1.0, false)
    if found and math.abs(groundZ - z) < 3.0 then z = groundZ end
    local ped = CreatePed(4, model, f.x, f.y, z, f.w, false, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    if f.scenario then TaskStartScenarioInPlace(ped, f.scenario, 0, true) end
    peds[f.id] = ped
    Bridge.addEntity(ped, {
        { name = TARGET[1].name, label = TARGET[1].label, icon = 'fa-solid fa-user-secret', distance = Config.InteractDistance,
          onSelect = function() openMenu(f) end },
    })
end

local function clear()
    for _, p in ipairs(points) do p:remove() end
    points = {}
    for id in pairs(peds) do despawnPed(id) end
end

local function load()
    clear()
    for _, f in ipairs(lib.callback.await('aip_receleur:server:getFences', false) or {}) do
        points[#points + 1] = lib.points.new({
            coords = vec3(f.x, f.y, f.z), distance = Config.SpawnDistance,
            onEnter = function() spawnPed(f) end,
            onExit = function() despawnPed(f.id) end,
        })
    end
end

Bridge.onLoaded(load)
RegisterNetEvent('aip_receleur:client:refresh', function()
    if Bridge.isLoaded() then load() end
end)

CreateThread(function()
    Bridge.waitTarget()
    if Bridge.isLoaded() then load() end
end)

RegisterNetEvent('aip_receleur:client:policeAlert', function(coords)
    Bridge.notify(locale('police_alert'), 'warning')
    local blip = AddBlipForRadius(coords.x + math.random(-60, 60), coords.y + math.random(-60, 60), coords.z, 120.0)
    SetBlipColour(blip, 1)
    SetBlipAlpha(blip, 120)
    SetTimeout((Config.Police.blipTime or 60) * 1000, function() RemoveBlip(blip) end)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == RES then clear() end
end)
