local L = Config.Laundering
local launderMode = L.mode == 'auto' and (Bridge.framework == 'esx' and 'account' or 'item') or L.mode

-- EN: Market of the day / FR : Cours du jour --------------------------------------------------
local prices = {}
for name, range in pairs(Config.Market.items) do
    prices[name] = math.random(range.min, math.max(range.min, range.max))
end

-- Fences ------------------------------------------------------------------------------------
local fences = {}

local function loadSaved()
    local ok, data = pcall(json.decode, LoadResourceFile(RES, 'data/fences.json') or '[]')
    return ok and type(data) == 'table' and data or {}
end

local function saveSaved(list)
    SaveResourceFile(RES, 'data/fences.json', json.encode(list, { indent = true }), -1)
end

local function buildFences()
    fences = {}
    for i, f in ipairs(Config.Fences) do
        fences[#fences + 1] = {
            id = 'c' .. i, label = f.label, model = f.model, scenario = f.scenario, hours = f.hours,
            buy = f.buy ~= false, launder = f.launder ~= false, coords = f.coords,
        }
    end
    local d = Config.PlacedFence
    for _, e in ipairs(loadSaved()) do
        fences[#fences + 1] = {
            id = e.id, label = d.label, model = d.model, scenario = d.scenario, hours = d.hours,
            buy = d.buy ~= false, launder = d.launder ~= false, coords = vec4(e.x, e.y, e.z, e.w), placed = true,
        }
    end
end
buildFences()

local function getFence(id)
    for _, f in ipairs(fences) do
        if f.id == id then return f end
    end
end

lib.callback.register('aip_receleur:server:getFences', function()
    local out = {}
    for i, f in ipairs(fences) do
        out[i] = { id = f.id, label = f.label, model = f.model, scenario = f.scenario, hours = f.hours,
            x = f.coords.x, y = f.coords.y, z = f.coords.z, w = f.coords.w }
    end
    return out
end)

-- Police ------------------------------------------------------------------------------------
local function isOfficer(job)
    if not job then return false end
    if Config.Police.onDutyOnly and not job.onDuty then return false end
    for _, name in ipairs(Config.Police.jobs or {}) do
        if job.name == name then return true end
    end
    for _, kind in ipairs(Config.Police.jobTypes or {}) do
        if job.type == kind then return true end
    end
    return false
end

local function officers()
    local list = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if isOfficer(Bridge.getJob(id)) then list[#list + 1] = id end
    end
    return list
end

-- Checks ------------------------------------------------------------------------------------
local cooldowns, busy = { sell = {}, launder = {} }, {}

local function remaining(kind, src)
    local t = cooldowns[kind][Bridge.getIdentifier(src) or src]
    return t and math.max(0, t - os.time()) or 0
end

local function currentHour()
    local t = GlobalState.currentTime
    if type(t) == 'table' then return t.hour end
end

local function check(src, fenceId)
    local fence = getFence(fenceId)
    if not fence then return nil, locale('unknown') end
    local ped = GetPlayerPed(src)
    if ped == 0 or #(GetEntityCoords(ped) - fence.coords.xyz) > Config.InteractDistance + 5.0 then
        return nil, locale('too_far')
    end
    if not IsOpenHour(currentHour(), fence.hours) then return nil, locale('closed') end
    if (Config.Police.minimum or 0) > 0 and #officers() < Config.Police.minimum then return nil, locale('no_police') end
    return fence
end

local function finish(src, fence, kind)
    local seconds = kind == 'sell' and Config.Market.cooldown or L.cooldown
    if seconds > 0 then cooldowns[kind][Bridge.getIdentifier(src) or src] = os.time() + seconds end
    if (Config.Police.alertChance or 0) > 0 and math.random(100) <= Config.Police.alertChance then
        local list = officers()
        if #list > 0 then Bridge.alertPolice(list, fence.coords.xyz) end
    end
end

-- Dirty money -------------------------------------------------------------------------------
local function dirtyOffer(src)
    local cap = L.maxPerVisit or 0
    if launderMode == 'account' then
        local total = Bridge.getMoney(src, L.account)
        return { total = total, value = cap > 0 and math.min(total, cap) or total }
    end
    local total, value, picked = 0, 0, {}
    for _, bill in ipairs(Bridge.getBills(src, L.item)) do
        bill.worth = bill.worth or L.defaultWorth
        if bill.worth > 0 then
            total = total + bill.worth * bill.count
            local n = bill.count
            if cap > 0 then n = math.min(n, math.floor((cap - value) / bill.worth)) end
            if n > 0 then
                picked[#picked + 1] = { bill = bill, count = n }
                value = value + n * bill.worth
            end
        end
    end
    return { total = total, value = value, picked = picked }
end

local function payoutOf(value) return math.floor(value * L.rate / 100) end

-- Offer -------------------------------------------------------------------------------------
lib.callback.register('aip_receleur:server:getOffer', function(src, fenceId)
    local fence, err = check(src, fenceId)
    if not fence then return { error = err } end
    local offer = { label = fence.label, buy = fence.buy, launder = fence.launder, items = {} }
    if fence.buy then
        for name, price in pairs(prices) do
            local count = Bridge.countItem(src, name)
            if count > 0 then
                offer.items[#offer.items + 1] = { name = name, label = Bridge.itemLabel(name), count = count, price = price }
            end
        end
        table.sort(offer.items, function(a, b) return a.label < b.label end)
    end
    if fence.launder then
        local d = dirtyOffer(src)
        offer.dirty = { total = d.total, value = d.value, payout = payoutOf(d.value), rate = L.rate }
    end
    return offer
end)

-- Sell --------------------------------------------------------------------------------------
local function sellItem(src, name, amount)
    local price = prices[name]
    if not price then return 0, 0 end
    amount = math.min(math.floor(tonumber(amount) or 0), Bridge.countItem(src, name))
    if amount <= 0 or not Bridge.removeItem(src, name, amount) then return 0, 0 end
    local total = price * amount
    Bridge.addMoney(src, Config.Market.account, total, 'aip_receleur')
    Bridge.log(src, ('sold %sx %s for %s'):format(amount, name, total))
    return total, amount
end

lib.callback.register('aip_receleur:server:sell', function(src, fenceId, name, amount)
    if busy[src] then return false, locale('busy') end
    local fence, err = check(src, fenceId)
    if not fence then return false, err end
    if not fence.buy then return false, locale('nothing_buy') end
    local wait = remaining('sell', src)
    if wait > 0 then return false, locale('cooldown', wait) end

    busy[src] = true
    local earned, sold = 0, 0
    if name == '*' then
        for item in pairs(prices) do
            earned = earned + sellItem(src, item, Bridge.countItem(src, item))
        end
    else
        earned, sold = sellItem(src, name, amount)
    end
    busy[src] = nil

    if earned <= 0 then return false, locale('sell_failed') end
    finish(src, fence, 'sell')
    if name == '*' then return true, locale('sold_all', FormatMoney(earned)) end
    return true, locale('sold', sold, Bridge.itemLabel(name), FormatMoney(earned))
end)

-- Launder -----------------------------------------------------------------------------------
lib.callback.register('aip_receleur:server:launder', function(src, fenceId)
    if busy[src] then return false, locale('busy') end
    local fence, err = check(src, fenceId)
    if not fence then return false, err end
    if not fence.launder then return false, locale('no_launder') end
    local wait = remaining('launder', src)
    if wait > 0 then return false, locale('cooldown', wait) end

    busy[src] = true
    local offer, value = dirtyOffer(src), 0
    if offer.value > 0 then
        if launderMode == 'account' then
            if Bridge.removeMoney(src, L.account, offer.value, 'aip_receleur') then value = offer.value end
        else
            for _, p in ipairs(offer.picked) do
                if Bridge.removeBills(src, L.item, p.bill, p.count) then value = value + p.count * p.bill.worth end
            end
        end
    end
    local payout = payoutOf(value)
    if payout > 0 then Bridge.addMoney(src, L.payAccount, payout, 'aip_receleur') end
    busy[src] = nil

    if value <= 0 then return false, locale(offer.total > 0 and 'launder_too_big' or 'no_dirty') end
    Bridge.log(src, ('laundered %s -> %s'):format(value, payout))
    finish(src, fence, 'launder')
    return true, locale('laundered', FormatMoney(value), FormatMoney(payout))
end)

AddEventHandler('playerDropped', function() busy[source] = nil end)

-- Admin commands ----------------------------------------------------------------------------
local function round(n) return math.floor(n * 100 + 0.5) / 100 end

lib.addCommand(Config.Commands.add, { help = locale('cmd_add_help'), restricted = Config.AdminAce }, function(src)
    if src <= 0 then return end
    local ped = GetPlayerPed(src)
    local c = GetEntityCoords(ped)
    local list = loadSaved()
    local id = ('p%d%d'):format(os.time(), math.random(100, 999))
    list[#list + 1] = { id = id, x = round(c.x), y = round(c.y), z = round(c.z), w = round(GetEntityHeading(ped)) }
    saveSaved(list)
    buildFences()
    TriggerClientEvent('aip_receleur:client:refresh', -1)
    Bridge.notify(src, locale('added', #list), 'success')
end)

lib.addCommand(Config.Commands.remove, { help = locale('cmd_remove_help'), restricted = Config.AdminAce }, function(src)
    if src <= 0 then return end
    local pos = GetEntityCoords(GetPlayerPed(src))
    local list, best, bestDist = loadSaved(), nil, 3.0
    for i, e in ipairs(list) do
        local dist = #(pos - vec3(e.x, e.y, e.z))
        if dist <= bestDist then best, bestDist = i, dist end
    end
    if not best then return Bridge.notify(src, locale('none_near'), 'error') end
    table.remove(list, best)
    saveSaved(list)
    buildFences()
    TriggerClientEvent('aip_receleur:client:refresh', -1)
    Bridge.notify(src, locale('removed'), 'success')
end)
