-- ============================================================================================
--  aip_commerces - Menu admin / Admin menu
-- ============================================================================================
local openAdmin

local function confirm(header, content)
    return lib.alertDialog({ header = header, content = content, centered = true, cancel = true }) == 'confirm'
end

local function shopForm(title, label, price)
    return lib.inputDialog(title, {
        { type = 'input', label = locale('admin_label'), default = label, min = 2, max = Config.MaxNameLength, required = true },
        { type = 'number', label = locale('admin_price'), default = price, min = 0, required = true },
    })
end

local function openShop(s)
    lib.registerContext({ id = 'aip_commerces_admin_shop', title = s.label, menu = 'aip_commerces_admin', options = {
        {
            title = locale('admin_set_counter'), icon = 'fa-solid fa-basket-shopping',
            onSelect = function() lib.callback.await('aip_commerces:admin:setPoint', false, s.id, 'counter') openAdmin() end,
        },
        {
            title = locale('admin_set_office'), icon = 'fa-solid fa-briefcase',
            onSelect = function() lib.callback.await('aip_commerces:admin:setPoint', false, s.id, 'office') openAdmin() end,
        },
        {
            title = locale('admin_edit'), icon = 'fa-solid fa-pen',
            onSelect = function()
                local r = shopForm(s.label, s.label, s.price)
                if r then lib.callback.await('aip_commerces:admin:edit', false, s.id, r[1], r[2]) end
                openAdmin()
            end,
        },
        {
            title = locale('admin_tp'), icon = 'fa-solid fa-location-arrow', disabled = not s.coords,
            onSelect = function() SetEntityCoords(cache.ped, s.coords.x, s.coords.y, s.coords.z, false, false, false, false) end,
        },
        {
            title = locale('admin_reset'), icon = 'fa-solid fa-rotate-left', disabled = not s.owner,
            onSelect = function()
                if confirm(s.label, locale('admin_reset_confirm', s.label)) then
                    lib.callback.await('aip_commerces:admin:reset', false, s.id)
                end
                openAdmin()
            end,
        },
        {
            title = locale('admin_delete'), icon = 'fa-solid fa-trash',
            onSelect = function()
                if confirm(s.label, locale('admin_delete_confirm', s.label)) then
                    lib.callback.await('aip_commerces:admin:delete', false, s.id)
                end
                openAdmin()
            end,
        },
    } })
    lib.showContext('aip_commerces_admin_shop')
end

openAdmin = function()
    local list = lib.callback.await('aip_commerces:admin:list', false)
    if not list then return end
    local opts = {
        {
            title = locale('admin_create'), description = locale('admin_create_desc'), icon = 'fa-solid fa-plus',
            onSelect = function()
                local r = shopForm(locale('admin_create'), nil, 150000)
                if r then lib.callback.await('aip_commerces:admin:create', false, r[1], r[2]) end
                openAdmin()
            end,
        },
    }
    for _, s in ipairs(list) do
        local desc = locale('admin_shop_desc', s.owner or locale('nobody'), s.price)
        if not s.hasOffice then desc = desc .. ' — ' .. locale('no_office') end
        opts[#opts + 1] = {
            title = ('#%s %s'):format(s.id, s.label),
            description = desc,
            icon = s.hasOffice and 'fa-solid fa-store' or 'fa-solid fa-triangle-exclamation',
            onSelect = function() openShop(s) end,
        }
    end
    lib.registerContext({ id = 'aip_commerces_admin', title = locale('admin_title'), options = opts })
    lib.showContext('aip_commerces_admin')
end

RegisterNetEvent('aip_commerces:admin', function() openAdmin() end)
