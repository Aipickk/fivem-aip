local config = require 'config'

-- Actions propres à chaque type de métier (remplies par client/jobs/*.lua)
JobMenu = { modules = {}, config = config }

---Enregistre les actions d'un type de métier (job.type, ou à défaut job.name)
---@param jobType string
---@param builder fun(job: table): table[] retourne une liste d'options ox_lib
function JobMenu.register(jobType, builder)
    JobMenu.modules[jobType] = builder
end

function JobMenu.notify(key, kind, ...)
    lib.notify({ title = locale('title'), description = locale(key, ...), type = kind or 'inform' })
end

-- Facturation -------------------------------------------------------------------------

local function sendInvoice()
    local players = lib.getNearbyPlayers(GetEntityCoords(cache.ped), config.invoice.distance, false)
    if #players == 0 then
        return JobMenu.notify('no_player_nearby', 'error')
    end

    local ids = {}
    for i = 1, #players do
        ids[i] = GetPlayerServerId(players[i].id)
    end

    local names = lib.callback.await('aip_menujob:server:getNames', false, ids) or {}
    local choices = {}
    for i = 1, #ids do
        choices[i] = { value = tostring(ids[i]), label = names[tostring(ids[i])] or locale('player_label', ids[i]) }
    end

    local input = lib.inputDialog(locale('invoice_title'), {
        { type = 'select', label = locale('invoice_customer'), options = choices, required = true, default = choices[1].value },
        { type = 'number', label = locale('invoice_amount'), min = 1, max = config.invoice.maxAmount, required = true },
        { type = 'input', label = locale('invoice_reason'), placeholder = locale('invoice_reason_placeholder'), required = true, max = 60 },
    })
    if not input then return end

    TriggerServerEvent('aip_menujob:server:invoice', tonumber(input[1]), input[2], input[3])
end

lib.callback.register('aip_menujob:client:invoiceRequest', function(data)
    local answer = lib.alertDialog({
        header = locale('invoice_received_title'),
        content = locale('invoice_received_content', data.company, data.amount, data.reason),
        centered = true,
        cancel = true,
        labels = { confirm = locale('invoice_pay'), cancel = locale('invoice_refuse') },
    })
    return answer == 'confirm'
end)

-- Menu ----------------------------------------------------------------------------------
-- Menu « liste » d'ox_lib : il ne bloque pas le personnage (flèches pour choisir, Entrée pour valider,
-- Retour arrière pour fermer). Les modules de métier renvoient des options au format
-- { title, description, icon, onSelect, readOnly }.

local function showOptions(title, options)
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
        id = 'aip_menujob',
        title = title,
        position = config.position,
        options = menuOptions,
    }, function(selected)
        local o = options[selected]
        if o and o.onSelect then o.onSelect() end
    end)
    lib.showMenu('aip_menujob')
end

local function openMenu()
    if IsPauseMenuActive() or IsEntityDead(cache.ped) or not LocalPlayer.state.isLoggedIn then return end
    if lib.getOpenMenu() == 'aip_menujob' then return lib.hideMenu(true) end

    local job = QBX.PlayerData and QBX.PlayerData.job
    if not job or job.name == 'unemployed' then
        return JobMenu.notify('no_job', 'error')
    end

    local grade = job.grade or {}
    local onDuty = job.onduty

    local options = {
        {
            title = ('%s — %s'):format(job.label or job.name, grade.name or ''),
            description = onDuty and locale('status_on') or (config.dutyInMenu and locale('status_off') or locale('status_off_point')),
            icon = 'id-badge',
            readOnly = true,
        },
    }

    if config.dutyInMenu then
        options[#options + 1] = {
            title = onDuty and locale('duty_off') or locale('duty_on'),
            icon = onDuty and 'right-from-bracket' or 'right-to-bracket',
            onSelect = function()
                TriggerServerEvent('QBCore:ToggleDuty')
            end,
        }
    end

    if onDuty then
        options[#options + 1] = {
            title = locale('invoice'),
            description = locale('invoice_desc'),
            icon = 'file-invoice-dollar',
            onSelect = sendInvoice,
        }

        local builder = JobMenu.modules[job.type] or JobMenu.modules[job.name]
        if builder then
            local extra = builder(job) or {}
            for i = 1, #extra do
                options[#options + 1] = extra[i]
            end
        end
    end

    if config.bossInMenu and job.isboss then
        options[#options + 1] = {
            title = locale('boss_menu'),
            description = locale('boss_menu_desc'),
            icon = 'briefcase',
            onSelect = function()
                exports.qbx_management:OpenBossMenu('job')
            end,
        }
    end

    showOptions(locale('menu_title'), options)
end

lib.addKeybind({
    name = 'aip_menujob',
    description = locale('keybind'),
    defaultKey = config.key,
    onPressed = openMenu,
})
