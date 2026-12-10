-- ============================================================================================
--  aip_commerces - Serveur / Server
--  EN: Shop positions are saved in data/shops.json (admin command), everything else in the database.
--  FR : Les positions des commerces sont dans data/shops.json (commande admin), le reste en base de données.
-- ============================================================================================
local DATA_FILE = 'data/shops.json'

local defs, nextId = {}, 1 -- [id] = { label, price, counter = {x,y,z}, office = {x,y,z} }
local shops = {}            -- [id] = { owner, ownerName, name, balance, open, employees, prices }
local ready = false

local function newState()
    return { balance = 0, open = true, employees = {}, prices = {} }
end

local function stashId(id) return 'aip_commerce_' .. id end

local function int(v)
    v = tonumber(v)
    return v and math.floor(v) or nil
end

local function round(v) return math.floor(v * 100 + 0.5) / 100 end

local function cleanName(name)
    if type(name) ~= 'string' then return nil end
    name = name:gsub('[<>~^\\]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if #name < 2 or #name > Config.MaxNameLength then return nil end
    return name
end

local function notify(src, msg, kind)
    TriggerClientEvent('ox_lib:notify', src, { title = locale('title'), description = msg, type = kind or 'inform' })
end

local function itemLabel(name)
    local item = exports.ox_inventory:Items(name)
    return item and item.label or name
end

-- Fichier data / Data file ------------------------------------------------------------------
local function loadDefs()
    local raw = LoadResourceFile(RES, DATA_FILE)
    local data = raw and json.decode(raw)
    if type(data) == 'table' then
        defs = data.shops or {}
        nextId = data.nextId or 1
    end
end

local function saveDefs()
    SaveResourceFile(RES, DATA_FILE, json.encode({ nextId = nextId, shops = defs }, { indent = true }), -1)
end

-- EN: Sends the public list of shops to every client / FR : Envoie la liste publique des commerces à tous les clients
local function publish()
    local list = {}
    for id, def in pairs(defs) do
        local s = shops[id]
        list[#list + 1] = {
            id = id,
            label = def.label,
            name = s.owner and s.name or def.label,
            owned = s.owner ~= nil,
            open = s.open,
            counter = def.counter,
            office = def.office,
        }
    end
    GlobalState.aip_commerces = list
end

local function registerStash(id)
    exports.ox_inventory:RegisterStash(stashId(id), defs[id].label, Config.Stash.slots, Config.Stash.weight)
end

-- Base de données / Database ----------------------------------------------------------------
local function saveShop(id)
    local s = shops[id]
    if not s.owner then
        MySQL.query('DELETE FROM aip_commerces WHERE id = ?', { id })
        MySQL.query('DELETE FROM aip_commerces_employees WHERE shop_id = ?', { id })
        MySQL.query('DELETE FROM aip_commerces_prices WHERE shop_id = ?', { id })
        MySQL.query('DELETE FROM aip_commerces_logs WHERE shop_id = ?', { id })
        return
    end
    MySQL.query([[INSERT INTO aip_commerces (id, owner, owner_name, name, balance, is_open) VALUES (?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE owner = VALUES(owner), owner_name = VALUES(owner_name), name = VALUES(name),
        balance = VALUES(balance), is_open = VALUES(is_open)]],
        { id, s.owner, s.ownerName, s.name, s.balance, s.open and 1 or 0 })
end

local function addLog(id, kind, text, amount)
    MySQL.insert('INSERT INTO aip_commerces_logs (shop_id, kind, text, amount) VALUES (?, ?, ?, ?)', { id, kind, text, amount or 0 })
end

local function createTables()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS aip_commerces (
        id VARCHAR(20) NOT NULL PRIMARY KEY,
        owner VARCHAR(64) NOT NULL,
        owner_name VARCHAR(100) DEFAULT NULL,
        name VARCHAR(60) DEFAULT NULL,
        balance INT NOT NULL DEFAULT 0,
        is_open TINYINT(1) NOT NULL DEFAULT 1)]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS aip_commerces_employees (
        shop_id VARCHAR(20) NOT NULL,
        identifier VARCHAR(64) NOT NULL,
        name VARCHAR(100) DEFAULT NULL,
        grade TINYINT NOT NULL DEFAULT 1,
        PRIMARY KEY (shop_id, identifier))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS aip_commerces_prices (
        shop_id VARCHAR(20) NOT NULL,
        item VARCHAR(100) NOT NULL,
        price INT NOT NULL,
        PRIMARY KEY (shop_id, item))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS aip_commerces_logs (
        id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
        shop_id VARCHAR(20) NOT NULL,
        kind VARCHAR(20) NOT NULL,
        text VARCHAR(255) NOT NULL,
        amount INT NOT NULL DEFAULT 0,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        INDEX (shop_id))]])
end

MySQL.ready(function()
    createTables()
    loadDefs()
    for id in pairs(defs) do
        shops[id] = newState()
        registerStash(id)
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM aip_commerces') or {}) do
        local s = shops[r.id]
        if s then
            s.owner, s.ownerName, s.balance = r.owner, r.owner_name, r.balance
            s.name = r.name or defs[r.id].label
            s.open = r.is_open == true or r.is_open == 1
        end
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM aip_commerces_employees') or {}) do
        local s = shops[r.shop_id]
        if s and s.owner then s.employees[r.identifier] = { name = r.name, grade = r.grade } end
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM aip_commerces_prices') or {}) do
        local s = shops[r.shop_id]
        if s and s.owner then s.prices[r.item] = r.price end
    end
    ready = true
    publish()
end)

-- Droits / Permissions ----------------------------------------------------------------------
local function getRole(src, id)
    local s = shops[id]
    if not s or not s.owner then return nil end
    local ident = Bridge.getIdentifier(src)
    if not ident then return nil end
    if s.owner == ident then return 'owner' end
    local e = s.employees[ident]
    if e then return e.grade >= GRADE_MANAGER and 'manager' or 'employee' end
end

local function near(src, id, point)
    local p = defs[id] and defs[id][point]
    if not p then return false end
    return #(GetEntityCoords(GetPlayerPed(src)) - vector3(p.x, p.y, p.z)) <= Config.MaxDistance
end

-- EN: Checks distance to the office and rank; returns the shop state / FR : Vérifie la distance au bureau et le rang
local function staff(src, id, need)
    if not ready or not defs[id] then return nil end
    if not near(src, id, 'office') then notify(src, locale('too_far'), 'error') return nil end
    local role = getRole(src, id)
    if not role then notify(src, locale('not_staff'), 'error') return nil end
    if RANKS[role] < RANKS[need] then notify(src, locale('no_permission'), 'error') return nil end
    return shops[id], role
end

local function resetShop(id)
    exports.ox_inventory:ClearInventory(stashId(id))
    shops[id] = newState()
    saveShop(id)
end

-- Bureau / Office ---------------------------------------------------------------------------
lib.callback.register('aip_commerces:getInfo', function(src, id)
    id = tostring(id)
    local def, s = defs[id], shops[id]
    if not ready or not def or not near(src, id, 'office') then return nil end
    local info = { label = def.label, price = def.price, owned = s.owner ~= nil }
    if not info.owned then return info end
    local role = getRole(src, id)
    info.role = role
    if not role then return info end
    info.name, info.open = s.name, s.open
    if RANKS[role] >= RANKS.manager then info.balance = s.balance end
    if role == 'owner' then
        local list = {}
        for ident, e in pairs(s.employees) do list[#list + 1] = { identifier = ident, name = e.name, grade = e.grade } end
        table.sort(list, function(a, b) return a.name < b.name end)
        info.employees, info.maxEmployees = list, Config.MaxEmployees
        info.sellPrice = math.floor(def.price * Config.SellBackPercent / 100)
    end
    return info
end)

lib.callback.register('aip_commerces:buyShop', function(src, id)
    id = tostring(id)
    local def, s = defs[id], shops[id]
    if not ready or not def or not near(src, id, 'office') then return false end
    if s.owner then notify(src, locale('already_owned'), 'error') return false end
    local ident = Bridge.getIdentifier(src)
    if not ident then return false end
    local count = 0
    for _, o in pairs(shops) do
        if o.owner == ident then count = count + 1 end
    end
    if count >= Config.MaxShopsPerPlayer then notify(src, locale('max_shops'), 'error') return false end
    s.owner = ident -- EN: reserved before payment / FR : réservé avant le paiement
    if not Bridge.removeMoney(src, Config.PurchaseAccount, def.price, 'aip_commerces') then
        s.owner = nil
        notify(src, locale('not_enough_money'), 'error')
        return false
    end
    s.ownerName, s.name, s.balance, s.open = Bridge.getName(src), def.label, 0, true
    s.employees, s.prices = {}, {}
    saveShop(id)
    addLog(id, 'buy', locale('history_bought', s.ownerName), -def.price)
    publish()
    notify(src, locale('shop_bought', def.label), 'success')
    return true
end)

lib.callback.register('aip_commerces:sellShop', function(src, id)
    id = tostring(id)
    local s = staff(src, id, 'owner')
    if not s then return false end
    local refund = math.floor(defs[id].price * Config.SellBackPercent / 100) + s.balance
    resetShop(id)
    publish()
    if refund > 0 then Bridge.addMoney(src, 'bank', refund, 'aip_commerces') end
    notify(src, locale('sold', refund), 'success')
    return true
end)

lib.callback.register('aip_commerces:openStock', function(src, id)
    id = tostring(id)
    if not staff(src, id, 'employee') then return false end
    exports.ox_inventory:forceOpenInventory(src, 'stash', stashId(id))
    return true
end)

lib.callback.register('aip_commerces:stockItems', function(src, id)
    id = tostring(id)
    local s = staff(src, id, 'manager')
    if not s then return nil end
    local counts = {}
    for _, slot in pairs(exports.ox_inventory:GetInventoryItems(stashId(id)) or {}) do
        counts[slot.name] = (counts[slot.name] or 0) + slot.count
    end
    for name in pairs(s.prices) do counts[name] = counts[name] or 0 end
    local list = {}
    for name, count in pairs(counts) do
        list[#list + 1] = { name = name, label = itemLabel(name), count = count, price = s.prices[name] }
    end
    table.sort(list, function(a, b) return a.label < b.label end)
    return list
end)

lib.callback.register('aip_commerces:setPrice', function(src, id, name, price)
    id, price = tostring(id), int(price)
    local s = staff(src, id, 'manager')
    if not s or type(name) ~= 'string' or not exports.ox_inventory:Items(name) then return false end
    if not price or price < 0 or price > Config.MaxItemPrice then
        notify(src, locale('invalid_price', Config.MaxItemPrice), 'error')
        return false
    end
    if price == 0 then
        s.prices[name] = nil
        MySQL.query('DELETE FROM aip_commerces_prices WHERE shop_id = ? AND item = ?', { id, name })
        notify(src, locale('price_removed', itemLabel(name)), 'success')
    else
        s.prices[name] = price
        MySQL.query('INSERT INTO aip_commerces_prices (shop_id, item, price) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE price = VALUES(price)', { id, name, price })
        notify(src, locale('price_set', itemLabel(name), price), 'success')
    end
    return true
end)

lib.callback.register('aip_commerces:withdraw', function(src, id, amount)
    id, amount = tostring(id), int(amount)
    local s = staff(src, id, 'manager')
    if not s or not amount or amount < 1 then return false end
    if s.balance < amount then notify(src, locale('not_enough_balance'), 'error') return false end
    s.balance = s.balance - amount
    Bridge.addMoney(src, Config.WithdrawAccount, amount, 'aip_commerces')
    saveShop(id)
    addLog(id, 'withdraw', locale('history_withdraw', Bridge.getName(src)), -amount)
    notify(src, locale('withdrawn', amount), 'success')
    return true
end)

lib.callback.register('aip_commerces:deposit', function(src, id, amount)
    id, amount = tostring(id), int(amount)
    local s = staff(src, id, 'employee')
    if not s or not amount or amount < 1 then return false end
    if not Bridge.removeMoney(src, 'cash', amount, 'aip_commerces') then notify(src, locale('not_enough_money'), 'error') return false end
    s.balance = s.balance + amount
    saveShop(id)
    addLog(id, 'deposit', locale('history_deposit', Bridge.getName(src)), amount)
    notify(src, locale('deposited', amount), 'success')
    return true
end)

lib.callback.register('aip_commerces:setOpen', function(src, id, state)
    id = tostring(id)
    local s = staff(src, id, 'manager')
    if not s then return false end
    s.open = state == true
    saveShop(id)
    publish()
    notify(src, locale(s.open and 'shop_opened' or 'shop_closed'), 'success')
    return true
end)

lib.callback.register('aip_commerces:rename', function(src, id, name)
    id, name = tostring(id), cleanName(name)
    local s = staff(src, id, 'owner')
    if not s then return false end
    if not name then notify(src, locale('invalid_name'), 'error') return false end
    s.name = name
    saveShop(id)
    publish()
    notify(src, locale('renamed', name), 'success')
    return true
end)

lib.callback.register('aip_commerces:history', function(src, id)
    id = tostring(id)
    if not staff(src, id, 'manager') then return nil end
    local rows = MySQL.query.await('SELECT text, amount, created_at FROM aip_commerces_logs WHERE shop_id = ? ORDER BY id DESC LIMIT ?', { id, Config.HistorySize }) or {}
    for _, r in ipairs(rows) do
        r.date = type(r.created_at) == 'number' and os.date('%d/%m %H:%M', math.floor(r.created_at / 1000)) or tostring(r.created_at)
        r.created_at = nil
    end
    return rows
end)

-- Employés / Employees ----------------------------------------------------------------------
lib.callback.register('aip_commerces:hire', function(src, id, target, grade)
    id, target, grade = tostring(id), int(target), int(grade)
    local s = staff(src, id, 'owner')
    if not s or (grade ~= GRADE_EMPLOYEE and grade ~= GRADE_MANAGER) then return false end
    if not target or target == src or not GetPlayerName(target)
        or #(GetEntityCoords(GetPlayerPed(target)) - GetEntityCoords(GetPlayerPed(src))) > 5.0 then
        notify(src, locale('player_not_found'), 'error')
        return false
    end
    local ident = Bridge.getIdentifier(target)
    if not ident then notify(src, locale('player_not_found'), 'error') return false end
    if ident == s.owner or s.employees[ident] then notify(src, locale('already_employee'), 'error') return false end
    local n = 0
    for _ in pairs(s.employees) do n = n + 1 end
    if n >= Config.MaxEmployees then notify(src, locale('max_employees'), 'error') return false end
    local name = Bridge.getName(target)
    s.employees[ident] = { name = name, grade = grade }
    MySQL.query('INSERT INTO aip_commerces_employees (shop_id, identifier, name, grade) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name), grade = VALUES(grade)', { id, ident, name, grade })
    notify(src, locale('hired', name), 'success')
    notify(target, locale('hired_target', s.name), 'success')
    return true
end)

lib.callback.register('aip_commerces:setGrade', function(src, id, ident, grade)
    id, grade = tostring(id), int(grade)
    local s = staff(src, id, 'owner')
    local e = s and s.employees[ident]
    if not e or (grade ~= GRADE_EMPLOYEE and grade ~= GRADE_MANAGER) then return false end
    e.grade = grade
    MySQL.query('UPDATE aip_commerces_employees SET grade = ? WHERE shop_id = ? AND identifier = ?', { grade, id, ident })
    notify(src, locale('grade_changed', e.name), 'success')
    return true
end)

lib.callback.register('aip_commerces:fire', function(src, id, ident)
    id = tostring(id)
    local s = staff(src, id, 'owner')
    local e = s and s.employees[ident]
    if not e then return false end
    s.employees[ident] = nil
    MySQL.query('DELETE FROM aip_commerces_employees WHERE shop_id = ? AND identifier = ?', { id, ident })
    notify(src, locale('fired', e.name), 'success')
    return true
end)

-- Comptoir / Counter ------------------------------------------------------------------------
lib.callback.register('aip_commerces:catalog', function(src, id)
    id = tostring(id)
    local s = shops[id]
    if not ready or not s or not near(src, id, 'counter') then return nil end
    if not s.owner or not s.open then notify(src, locale('closed'), 'error') return nil end
    local items = {}
    for name, price in pairs(s.prices) do
        local count = exports.ox_inventory:Search(stashId(id), 'count', name) or 0
        if count > 0 then items[#items + 1] = { name = name, label = itemLabel(name), price = price, count = count } end
    end
    table.sort(items, function(a, b) return a.label < b.label end)
    return { name = s.name, items = items }
end)

lib.callback.register('aip_commerces:buyItem', function(src, id, name, qty, method)
    id, qty = tostring(id), int(qty)
    local s = shops[id]
    if not ready or not s or not near(src, id, 'counter') then return false end
    if not s.owner or not s.open then notify(src, locale('closed'), 'error') return false end
    local price = s.prices[name]
    if not price or not qty or qty < 1 or qty > 1000 or not Config.PaymentMethods[method] then return false end
    local stash = stashId(id)
    if (exports.ox_inventory:Search(stash, 'count', name) or 0) < qty then notify(src, locale('not_enough_stock'), 'error') return false end
    if not exports.ox_inventory:CanCarryItem(src, name, qty) then notify(src, locale('cannot_carry'), 'error') return false end
    local total = price * qty
    if Bridge.getMoney(src, method) < total then notify(src, locale('not_enough_money'), 'error') return false end
    if not exports.ox_inventory:RemoveItem(stash, name, qty) then notify(src, locale('not_enough_stock'), 'error') return false end
    if not Bridge.removeMoney(src, method, total, 'aip_commerces') then
        exports.ox_inventory:AddItem(stash, name, qty)
        notify(src, locale('not_enough_money'), 'error')
        return false
    end
    if not exports.ox_inventory:AddItem(src, name, qty) then
        exports.ox_inventory:AddItem(stash, name, qty)
        Bridge.addMoney(src, method, total, 'aip_commerces')
        notify(src, locale('cannot_carry'), 'error')
        return false
    end
    local income = total - math.floor(total * Config.SaleTaxPercent / 100)
    s.balance = s.balance + income
    saveShop(id)
    local label = itemLabel(name)
    addLog(id, 'sale', locale('history_sale', qty, label), income)
    notify(src, locale('bought_item', qty, label, total), 'success')
    return true
end)

-- Admin -------------------------------------------------------------------------------------
local function isAdmin(src) return IsPlayerAceAllowed(src, 'command.' .. Config.AdminCommand) end

local function here(src)
    local c = GetEntityCoords(GetPlayerPed(src))
    return { x = round(c.x), y = round(c.y), z = round(c.z) }
end

lib.addCommand(Config.AdminCommand, { help = locale('cmd_help'), restricted = Config.AdminGroup }, function(src)
    if src > 0 then TriggerClientEvent('aip_commerces:admin', src) end
end)

lib.callback.register('aip_commerces:admin:list', function(src)
    if not isAdmin(src) or not ready then return nil end
    local list = {}
    for id, def in pairs(defs) do
        list[#list + 1] = { id = id, label = def.label, price = def.price, owner = shops[id].ownerName, coords = def.counter, hasOffice = def.office ~= nil }
    end
    table.sort(list, function(a, b) return tonumber(a.id) < tonumber(b.id) end)
    return list
end)

lib.callback.register('aip_commerces:admin:create', function(src, label, price)
    label, price = cleanName(label), int(price)
    if not isAdmin(src) or not ready then return false end
    if not label or not price or price < 0 then notify(src, locale('invalid_name'), 'error') return false end
    local id = tostring(nextId)
    nextId = nextId + 1
    defs[id] = { label = label, price = price, counter = here(src) }
    shops[id] = newState()
    registerStash(id)
    saveDefs()
    publish()
    notify(src, locale('admin_created', label), 'success')
    return id
end)

lib.callback.register('aip_commerces:admin:setPoint', function(src, id, point)
    id = tostring(id)
    if not isAdmin(src) or not defs[id] or (point ~= 'counter' and point ~= 'office') then return false end
    defs[id][point] = here(src)
    saveDefs()
    publish()
    notify(src, locale('admin_point_set'), 'success')
    return true
end)

lib.callback.register('aip_commerces:admin:edit', function(src, id, label, price)
    id, label, price = tostring(id), cleanName(label), int(price)
    if not isAdmin(src) or not defs[id] then return false end
    if not label or not price or price < 0 then notify(src, locale('invalid_name'), 'error') return false end
    defs[id].label, defs[id].price = label, price
    registerStash(id)
    saveDefs()
    publish()
    notify(src, locale('admin_edited'), 'success')
    return true
end)

lib.callback.register('aip_commerces:admin:reset', function(src, id)
    id = tostring(id)
    if not isAdmin(src) or not defs[id] then return false end
    resetShop(id)
    publish()
    notify(src, locale('admin_reset_done'), 'success')
    return true
end)

lib.callback.register('aip_commerces:admin:delete', function(src, id)
    id = tostring(id)
    if not isAdmin(src) or not defs[id] then return false end
    resetShop(id)
    defs[id], shops[id] = nil, nil
    saveDefs()
    publish()
    notify(src, locale('admin_deleted'), 'success')
    return true
end)
