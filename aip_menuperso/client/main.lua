local config = require 'config'

local MENU_MAIN = 'aip_menuperso'
local MENU_PAPERS = 'aip_menuperso_papiers'

local function notify(key, kind, ...)
    lib.notify({ title = locale('title'), description = locale(key, ...), type = kind or 'inform' })
end

---12345 -> "12 345"
local function formatMoney(amount)
    local s = tostring(math.floor(tonumber(amount) or 0))
    local formatted = s:reverse():gsub('(%d%d%d)', '%1 '):reverse()
    return (formatted:gsub('^ ', ''))
end

local function getCash()
    local money = QBX.PlayerData and QBX.PlayerData.money
    return money and money.cash or 0
end

-- Menus « liste » d'ox_lib : ils ne bloquent pas le personnage
-- (flèches pour choisir, Entrée pour valider, Retour arrière pour revenir / fermer).
local function showOptions(id, title, options, onBack)
    local menuOptions = {}
    for i = 1, #options do
        local o = options[i]
        menuOptions[i] = {
            label = o.title,
            description = o.description,
            icon = o.icon,
            close = not o.readOnly,
        }
    end

    lib.registerMenu({
        id = id,
        title = title,
        position = config.position,
        options = menuOptions,
        onClose = onBack,
    }, function(selected)
        local o = options[selected]
        if o and o.onSelect then o.onSelect() end
    end)
    lib.showMenu(id)
end

local openMenu

-- Donner de l'argent liquide -------------------------------------------------------------

local function giveMoney()
    local cash = getCash()
    if cash < 1 then
        return notify('no_cash', 'error')
    end

    local players = lib.getNearbyPlayers(GetEntityCoords(cache.ped), config.give.distance, false)
    if #players == 0 then
        return notify('no_player_nearby', 'error')
    end

    local ids = {}
    for i = 1, #players do
        ids[i] = GetPlayerServerId(players[i].id)
    end

    local names = lib.callback.await('aip_menuperso:server:getNames', false, ids) or {}
    local choices = {}
    for i = 1, #ids do
        choices[i] = { value = tostring(ids[i]), label = names[tostring(ids[i])] or locale('player_label', ids[i]) }
    end

    local input = lib.inputDialog(locale('give_title'), {
        { type = 'select', label = locale('give_to'), options = choices, required = true, default = choices[1].value },
        { type = 'number', label = locale('give_amount', formatMoney(cash)), min = 1, max = math.min(cash, config.give.max), required = true },
    })
    if not input then return end

    TriggerServerEvent('aip_menuperso:server:giveCash', tonumber(input[1]), input[2])
end

RegisterNetEvent('aip_menuperso:client:giveAnim', function()
    if cache.vehicle or IsEntityDead(cache.ped) then return end
    lib.requestAnimDict('mp_common')
    -- 49 = haut du corps seulement : le personnage peut continuer à bouger
    TaskPlayAnim(cache.ped, 'mp_common', 'givetake1_a', 8.0, -8.0, 2000, 49, 0, false, false, false)
    RemoveAnimDict('mp_common')
end)

-- Papiers ----------------------------------------------------------------------------------

local function itemLabel(name)
    local item = exports.ox_inventory:Items(name)
    return item and item.label or name
end

local function showCard(item, toOthers)
    local target
    if toOthers then
        local playerId = lib.getClosestPlayer(GetEntityCoords(cache.ped), config.showDistance, false)
        if not playerId then
            return notify('no_player_nearby', 'error')
        end
        target = GetPlayerServerId(playerId)
    end
    TriggerServerEvent('aip_menuperso:server:showCard', item, target)
end

local function openPapers()
    local names = {}
    for i = 1, #config.cards do names[i] = config.cards[i].item end
    local counts = exports.ox_inventory:Search('count', names) or {}
    if type(counts) ~= 'table' then counts = { [names[1]] = counts } end

    local options = {}
    for i = 1, #config.cards do
        local card = config.cards[i]
        if (counts[card.item] or 0) > 0 then
            local label = itemLabel(card.item)
            options[#options + 1] = {
                title = locale('card_show', label),
                description = locale('card_show_desc'),
                icon = card.icon,
                onSelect = function() showCard(card.item, true) end,
            }
            options[#options + 1] = {
                title = locale('card_look', label),
                description = locale('card_look_desc'),
                icon = 'eye',
                onSelect = function() showCard(card.item, false) end,
            }
        end
    end

    if #options == 0 then
        options[1] = {
            title = locale('no_papers'),
            description = locale('no_papers_desc'),
            icon = 'circle-info',
            readOnly = true,
        }
    end

    showOptions(MENU_PAPERS, locale('papers_title'), options, function() openMenu() end)
end

-- Menu principal ---------------------------------------------------------------------------

openMenu = function()
    local data = QBX.PlayerData
    local charinfo = data.charinfo or {}
    local job = data.job or {}
    local grade = job.grade or {}

    local jobOption
    if not job.name or job.name == 'unemployed' then
        jobOption = {
            title = locale('job_none'),
            description = locale('job_none_desc'),
            icon = 'briefcase',
            readOnly = true,
        }
    else
        local status = job.onduty and locale('status_on') or locale('status_off')
        local salary = tonumber(job.payment) or tonumber(grade.payment)
        jobOption = {
            title = locale('job_line', job.label or job.name),
            description = salary and locale('job_desc_salary', grade.name or '-', status, formatMoney(salary))
                or locale('job_desc', grade.name or '-', status),
            icon = 'briefcase',
            readOnly = true,
        }
    end

    local options = {
        {
            title = ('%s %s'):format(charinfo.firstname or '', charinfo.lastname or ''),
            description = locale('citizenid', data.citizenid or '-'),
            icon = 'user',
            readOnly = true,
        },
        {
            title = locale('cash_line', formatMoney(getCash())),
            description = locale('cash_desc'),
            icon = 'money-bill-wave',
            readOnly = true,
        },
        {
            title = locale('give'),
            description = locale('give_desc'),
            icon = 'hand-holding-dollar',
            onSelect = giveMoney,
        },
        {
            title = locale('papers'),
            description = locale('papers_desc'),
            icon = 'id-card',
            onSelect = openPapers,
        },
        jobOption,
    }

    showOptions(MENU_MAIN, locale('menu_title'), options)
end

local function toggleMenu()
    if IsPauseMenuActive() or IsEntityDead(cache.ped) or not LocalPlayer.state.isLoggedIn then return end

    local open = lib.getOpenMenu()
    if open == MENU_MAIN or open == MENU_PAPERS then
        return lib.hideMenu(false)
    end

    openMenu()
end

lib.addKeybind({
    name = 'aip_menuperso',
    description = locale('keybind'),
    defaultKey = config.key,
    onPressed = toggleMenu,
})
