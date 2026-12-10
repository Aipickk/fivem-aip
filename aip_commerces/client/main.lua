-- ============================================================================================
--  aip_commerces - Client
-- ============================================================================================
local zones, blips, shops = {}, {}, {}
local openOffice

local function notify(msg, kind)
    lib.notify({ title = locale('title'), description = msg, type = kind or 'inform' })
end

local function confirm(header, content)
    return lib.alertDialog({ header = header, content = content, centered = true, cancel = true }) == 'confirm'
end

-- Comptoir / Counter ------------------------------------------------------------------------
local function buyItem(id, it)
    local methods = {}
    for method, enabled in pairs(Config.PaymentMethods) do
        if enabled then methods[#methods + 1] = { value = method, label = locale('pay_' .. method) } end
    end
    local r = lib.inputDialog(it.label, {
        { type = 'number', label = locale('quantity'), default = 1, min = 1, max = it.count, required = true },
        { type = 'select', label = locale('payment'), options = methods, default = methods[1] and methods[1].value, required = true },
    })
    if not r then return end
    lib.callback.await('aip_commerces:buyItem', false, id, it.name, r[1], r[2])
end

local function openCatalog(id)
    local data = lib.callback.await('aip_commerces:catalog', false, id)
    if not data then return end
    if #data.items == 0 then return notify(locale('catalog_empty'), 'error') end
    local opts = {}
    for _, it in ipairs(data.items) do
        opts[#opts + 1] = {
            title = it.label,
            description = locale('catalog_line', it.price, it.count),
            icon = 'fa-solid fa-tag',
            onSelect = function() buyItem(id, it) end,
        }
    end
    lib.registerContext({ id = 'aip_commerces_catalog', title = data.name, options = opts })
    lib.showContext('aip_commerces_catalog')
end

-- Bureau / Office ---------------------------------------------------------------------------
local function openPrices(id)
    local list = lib.callback.await('aip_commerces:stockItems', false, id)
    if not list then return end
    if #list == 0 then return notify(locale('stock_empty'), 'error') end
    local opts = {}
    for _, it in ipairs(list) do
        opts[#opts + 1] = {
            title = it.label,
            description = it.price and locale('price_line_on', it.price, it.count) or locale('price_line_off', it.count),
            icon = it.price and 'fa-solid fa-tag' or 'fa-regular fa-eye-slash',
            onSelect = function()
                local r = lib.inputDialog(it.label, {
                    { type = 'number', label = locale('set_price'), default = it.price or 0, min = 0, max = Config.MaxItemPrice, required = true },
                })
                if r then lib.callback.await('aip_commerces:setPrice', false, id, it.name, r[1]) end
                openPrices(id)
            end,
        }
    end
    lib.registerContext({ id = 'aip_commerces_prices', title = locale('menu_prices'), menu = 'aip_commerces_office', options = opts })
    lib.showContext('aip_commerces_prices')
end

local function openHistory(id)
    local rows = lib.callback.await('aip_commerces:history', false, id)
    if not rows then return end
    local opts = {}
    for _, r in ipairs(rows) do
        opts[#opts + 1] = {
            title = r.text,
            description = ('%s — %s%s $'):format(r.date, r.amount >= 0 and '+' or '', r.amount),
            icon = r.amount >= 0 and 'fa-solid fa-arrow-up' or 'fa-solid fa-arrow-down',
            readOnly = true,
        }
    end
    if #opts == 0 then opts[1] = { title = locale('history_empty'), readOnly = true } end
    lib.registerContext({ id = 'aip_commerces_history', title = locale('menu_history'), menu = 'aip_commerces_office', options = opts })
    lib.showContext('aip_commerces_history')
end

local function gradeOptions()
    return {
        { value = GRADE_EMPLOYEE, label = locale('role_employee') },
        { value = GRADE_MANAGER, label = locale('role_manager') },
    }
end

local function openEmployees(id, info)
    local opts = {
        {
            title = locale('menu_hire'),
            icon = 'fa-solid fa-user-plus',
            disabled = #info.employees >= info.maxEmployees,
            onSelect = function()
                local r = lib.inputDialog(locale('menu_hire'), {
                    { type = 'number', label = locale('hire_id'), min = 1, required = true },
                    { type = 'select', label = locale('grade'), options = gradeOptions(), default = GRADE_EMPLOYEE, required = true },
                })
                if r then lib.callback.await('aip_commerces:hire', false, id, r[1], r[2]) end
                openOffice(id)
            end,
        },
    }
    for _, e in ipairs(info.employees) do
        local manager = e.grade >= GRADE_MANAGER
        opts[#opts + 1] = {
            title = e.name,
            description = locale(manager and 'role_manager' or 'role_employee'),
            icon = 'fa-solid fa-user',
            onSelect = function()
                lib.registerContext({ id = 'aip_commerces_employee', title = e.name, menu = 'aip_commerces_employees', options = {
                    {
                        title = locale(manager and 'demote' or 'promote'),
                        icon = manager and 'fa-solid fa-arrow-down' or 'fa-solid fa-arrow-up',
                        onSelect = function()
                            lib.callback.await('aip_commerces:setGrade', false, id, e.identifier, manager and GRADE_EMPLOYEE or GRADE_MANAGER)
                            openOffice(id)
                        end,
                    },
                    {
                        title = locale('fire'),
                        icon = 'fa-solid fa-user-xmark',
                        onSelect = function()
                            if confirm(e.name, locale('fired_confirm', e.name)) then
                                lib.callback.await('aip_commerces:fire', false, id, e.identifier)
                            end
                            openOffice(id)
                        end,
                    },
                } })
                lib.showContext('aip_commerces_employee')
            end,
        }
    end
    lib.registerContext({ id = 'aip_commerces_employees', title = locale('menu_employees'), menu = 'aip_commerces_office', options = opts })
    lib.showContext('aip_commerces_employees')
end

local function askAmount(title)
    local r = lib.inputDialog(title, { { type = 'number', label = locale('amount'), min = 1, required = true } })
    return r and r[1]
end

openOffice = function(id)
    local info = lib.callback.await('aip_commerces:getInfo', false, id)
    if not info then return end

    if not info.owned then
        lib.registerContext({ id = 'aip_commerces_office', title = info.label, options = {
            {
                title = locale('buy_shop'),
                description = locale('buy_shop_desc', info.price),
                icon = 'fa-solid fa-file-signature',
                onSelect = function()
                    if confirm(info.label, locale('buy_shop_confirm', info.label, info.price)) then
                        lib.callback.await('aip_commerces:buyShop', false, id)
                    end
                end,
            },
        } })
        return lib.showContext('aip_commerces_office')
    end

    if not info.role then return notify(locale('not_staff'), 'error') end
    local rank = RANKS[info.role]
    local opts = {
        {
            title = locale('info_role', locale('role_' .. info.role)),
            description = locale(info.open and 'status_open' or 'status_closed'),
            icon = 'fa-solid fa-id-badge',
            readOnly = true,
        },
    }
    if info.balance then
        opts[#opts + 1] = { title = locale('info_balance', info.balance), icon = 'fa-solid fa-cash-register', readOnly = true }
    end
    opts[#opts + 1] = {
        title = locale('menu_stock'), description = locale('menu_stock_desc'), icon = 'fa-solid fa-boxes-stacked',
        onSelect = function() lib.callback.await('aip_commerces:openStock', false, id) end,
    }
    if rank >= RANKS.manager then
        opts[#opts + 1] = {
            title = locale('menu_prices'), description = locale('menu_prices_desc'), icon = 'fa-solid fa-tags',
            onSelect = function() openPrices(id) end,
        }
        opts[#opts + 1] = {
            title = locale('menu_withdraw'), icon = 'fa-solid fa-money-bill-transfer',
            onSelect = function()
                local amount = askAmount(locale('menu_withdraw'))
                if amount then lib.callback.await('aip_commerces:withdraw', false, id, amount) end
                openOffice(id)
            end,
        }
    end
    opts[#opts + 1] = {
        title = locale('menu_deposit'), icon = 'fa-solid fa-piggy-bank',
        onSelect = function()
            local amount = askAmount(locale('menu_deposit'))
            if amount then lib.callback.await('aip_commerces:deposit', false, id, amount) end
            openOffice(id)
        end,
    }
    if rank >= RANKS.manager then
        opts[#opts + 1] = {
            title = locale(info.open and 'menu_close' or 'menu_open'),
            icon = info.open and 'fa-solid fa-door-closed' or 'fa-solid fa-door-open',
            onSelect = function()
                lib.callback.await('aip_commerces:setOpen', false, id, not info.open)
                openOffice(id)
            end,
        }
        opts[#opts + 1] = { title = locale('menu_history'), icon = 'fa-solid fa-clock-rotate-left', onSelect = function() openHistory(id) end }
    end
    if rank >= RANKS.owner then
        opts[#opts + 1] = {
            title = locale('menu_employees'),
            description = locale('menu_employees_desc', #info.employees, info.maxEmployees),
            icon = 'fa-solid fa-users',
            onSelect = function() openEmployees(id, info) end,
        }
        opts[#opts + 1] = {
            title = locale('menu_rename'), icon = 'fa-solid fa-pen',
            onSelect = function()
                local r = lib.inputDialog(locale('menu_rename'), {
                    { type = 'input', label = locale('new_name'), default = info.name, min = 2, max = Config.MaxNameLength, required = true },
                })
                if r then lib.callback.await('aip_commerces:rename', false, id, r[1]) end
                openOffice(id)
            end,
        }
        opts[#opts + 1] = {
            title = locale('menu_sell'), icon = 'fa-solid fa-handshake',
            onSelect = function()
                if confirm(info.name, locale('sell_confirm', info.name, info.sellPrice, info.balance)) then
                    lib.callback.await('aip_commerces:sellShop', false, id)
                end
            end,
        }
    end
    lib.registerContext({ id = 'aip_commerces_office', title = info.name, options = opts })
    lib.showContext('aip_commerces_office')
end

-- Points et blips / Points and blips --------------------------------------------------------
local function clear()
    for _, z in ipairs(zones) do Bridge.removeZone(z) end
    for _, b in ipairs(blips) do RemoveBlip(b) end
    zones, blips = {}, {}
end

local function build(list)
    clear()
    shops = {}
    for _, s in ipairs(list or {}) do
        shops[s.id] = s
        if s.counter then
            zones[#zones + 1] = Bridge.addZone('aip_commerce_counter_' .. s.id, s.counter, {
                {
                    label = locale('target_counter'),
                    icon = 'fa-solid fa-basket-shopping',
                    onSelect = function() openCatalog(s.id) end,
                    canInteract = function() local cur = shops[s.id] return cur and cur.owned and cur.open end,
                },
            })
            if Config.Blip.enabled and (s.owned or Config.Blip.showForSale) then
                local b = AddBlipForCoord(s.counter.x, s.counter.y, s.counter.z)
                SetBlipSprite(b, Config.Blip.sprite)
                SetBlipScale(b, Config.Blip.scale)
                SetBlipColour(b, s.owned and Config.Blip.colorOwned or Config.Blip.colorForSale)
                SetBlipAsShortRange(b, true)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(s.owned and s.name or locale('for_sale', s.label))
                EndTextCommandSetBlipName(b)
                blips[#blips + 1] = b
            end
        end
        if s.office then
            zones[#zones + 1] = Bridge.addZone('aip_commerce_office_' .. s.id, s.office, {
                { label = locale('target_office'), icon = 'fa-solid fa-briefcase', onSelect = function() openOffice(s.id) end },
            })
        end
    end
end

AddStateBagChangeHandler('aip_commerces', 'global', function(_, _, value)
    build(value)
end)

CreateThread(function()
    if GlobalState.aip_commerces then build(GlobalState.aip_commerces) end
end)

AddEventHandler('onResourceStop', function(res)
    if res == RES then clear() end
end)
