local config = require 'config'

local KVP_KEY = 'settings'

local nuiReady = false
local editing = false
local hiddenByExport = false
local hudVisible = nil
local radarShown = nil
local minimapMode = config.defaults.minimap
local lastData = {}

-- Textes envoyés à l'interface (traduits via locales/*.json)
local UI_KEYS = {
    'ui_title', 'ui_hint', 'ui_elements', 'ui_display', 'ui_style', 'ui_colors', 'ui_scale', 'ui_opacity',
    'ui_status_dir', 'ui_vehicle_dir', 'ui_speed_unit', 'ui_autohide', 'ui_minimap',
    'ui_save', 'ui_cancel', 'ui_reset',
    'style_circles', 'style_bars', 'colors_color', 'colors_mono', 'dir_row', 'dir_column',
    'minimap_always', 'minimap_vehicle',
    'group_status', 'group_vehicle',
    'el_health', 'el_armor', 'el_hunger', 'el_thirst',
    'el_speed', 'el_fuel', 'el_engine', 'el_seatbelt',
}

-- Classes de véhicules sans ceinture (motos, vélos, bateaux, hélicoptères, avions, trains)
local NO_BELT = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }

local function loadSaved()
    local raw = GetResourceKvpString(KVP_KEY)
    if not raw or raw == '' then return nil end
    local ok, decoded = pcall(json.decode, raw)
    if ok and type(decoded) == 'table' then return decoded end
    return nil
end

local function applyMinimapMode(saved)
    local mode = saved and saved.minimap
    minimapMode = (mode == 'vehicle') and 'vehicle' or 'always'
    radarShown = nil -- force la mise à jour de la minicarte
end

local function sendInit()
    local strings = {}
    for i = 1, #UI_KEYS do
        strings[UI_KEYS[i]] = locale(UI_KEYS[i])
    end

    local saved = loadSaved()
    applyMinimapMode(saved)

    SendNUIMessage({
        action = 'init',
        defaults = config.defaults,
        saved = saved,
        strings = strings,
        lang = GetConvar('ox:locale', 'en'),
    })
end

local function openEditor()
    if editing or not nuiReady then return end
    if not LocalPlayer.state.isLoggedIn or IsPauseMenuActive() then return end
    editing = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'edit' })
end

local function closeEditor()
    editing = false
    SetNuiFocus(false, false)
end

local function resetSettings()
    DeleteResourceKvp(KVP_KEY)
    applyMinimapMode(nil)
    if nuiReady then sendInit() end
    lib.notify({ description = locale('reset_done'), type = 'success' })
end

-- Callbacks de l'interface ---------------------------------------------------

RegisterNUICallback('ready', function(_, cb)
    nuiReady = true
    sendInit()
    cb('ok')
end)

RegisterNUICallback('save', function(data, cb)
    if type(data) == 'table' and type(data.settings) == 'table' then
        SetResourceKvp(KVP_KEY, json.encode(data.settings))
        applyMinimapMode(data.settings)
    end
    closeEditor()
    cb('ok')
end)

RegisterNUICallback('close', function(_, cb)
    closeEditor()
    cb('ok')
end)

-- Commande, touche et menu radial -------------------------------------------

RegisterCommand(config.command, function(_, args)
    if args[1] and args[1]:lower() == 'reset' then
        resetSettings()
    else
        openEditor()
    end
end, false)

RegisterKeyMapping(config.command, locale('keymap'), 'keyboard', config.defaultKey or '')

CreateThread(function()
    Wait(1000)
    TriggerEvent('chat:addSuggestion', '/' .. config.command, locale('suggestion'), {
        { name = 'reset', help = locale('suggestion_reset') },
    })
end)

if config.radialMenu then
    lib.addRadialItem({
        id = 'aip_hud_edit',
        icon = 'sliders',
        label = locale('radial'),
        onSelect = openEditor,
    })
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if config.radialMenu then lib.removeRadialItem('aip_hud_edit') end
    if editing then SetNuiFocus(false, false) end
    SetBigmapActive(false, false)
    DisplayRadar(true)
end)

-- Permet à d'autres scripts de cacher le HUD (cinématiques, menus...)
exports('SetHidden', function(state)
    hiddenByExport = state and true or false
end)

-- Lecture des données ---------------------------------------------------------

local function clampPercent(value)
    value = math.floor(value + 0.5)
    if value < 0 then return 0 end
    if value > 100 then return 100 end
    return value
end

local function getHealth(ped)
    local maxHealth = GetEntityMaxHealth(ped) - 100
    if maxHealth <= 0 then return 0 end
    return clampPercent((GetEntityHealth(ped) - 100) / maxHealth * 100)
end

local function getStatus(name)
    local value = LocalPlayer.state[name]
    if value == nil and QBX.PlayerData and QBX.PlayerData.metadata then
        value = QBX.PlayerData.metadata[name]
    end
    return clampPercent(tonumber(value) or 100)
end

local function collect()
    local ped = cache.ped
    local data = {
        health = getHealth(ped),
        armor = clampPercent(GetPedArmour(ped)),
        hunger = getStatus('hunger'),
        thirst = getStatus('thirst'),
        inVehicle = false,
    }

    local vehicle = cache.vehicle
    if vehicle and vehicle ~= 0 then
        local class = GetVehicleClass(vehicle)
        local fuel = Entity(vehicle).state.fuel or GetVehicleFuelLevel(vehicle)
        local engine = GetVehicleEngineHealth(vehicle)

        data.inVehicle = true
        data.speed = math.floor(GetEntitySpeed(vehicle) * 10 + 0.5) / 10 -- m/s
        data.hasFuel = class ~= 13
        data.fuel = clampPercent(tonumber(fuel) or 0)
        data.hasEngine = class ~= 13
        data.engine = clampPercent(engine / 10)
        data.hasBelt = not NO_BELT[class]
        data.belt = (LocalPlayer.state.seatbelt or LocalPlayer.state.harness) and true or false
    end

    return data
end

local function hasChanged(data)
    for key, value in pairs(data) do
        if lastData[key] ~= value then return true end
    end
    for key in pairs(lastData) do
        if data[key] == nil then return true end
    end
    return false
end

-- Boucle principale ------------------------------------------------------------

CreateThread(function()
    while true do
        local sleep = config.refreshOnFoot

        if nuiReady then
            local loggedIn = LocalPlayer.state.isLoggedIn
            local visible = loggedIn
                and not hiddenByExport
                and not IsPauseMenuActive()
                and not IsScreenFadedOut()
                and not LocalPlayer.state.invOpen
                or false

            if visible ~= hudVisible then
                hudVisible = visible
                SendNUIMessage({ action = 'visible', value = visible })
            end

            if loggedIn then
                local data = collect()
                if hasChanged(data) then
                    lastData = data
                    SendNUIMessage({ action = 'update', data = data })
                end

                local wantRadar = minimapMode == 'always' or data.inVehicle
                if wantRadar ~= radarShown then
                    radarShown = wantRadar
                    DisplayRadar(wantRadar)
                end

                if data.inVehicle then sleep = config.refreshInVehicle end
            end
        end

        Wait(sleep)
    end
end)

-- Cache les barres de santé/armure d'origine sous la minicarte
if config.hideDefaultBars then
    CreateThread(function()
        local minimap = RequestScaleformMovie('minimap')
        while not HasScaleformMovieLoaded(minimap) do Wait(0) end

        -- Attend que le joueur soit en jeu, puis rafraîchit la minicarte
        -- et la remet bien à sa taille normale (petite).
        while not LocalPlayer.state.isLoggedIn do Wait(500) end
        Wait(1000)
        SetBigmapActive(true, false)
        Wait(100)
        SetBigmapActive(false, false)
        Wait(1000)
        if IsBigmapActive() then SetBigmapActive(false, false) end

        while true do
            BeginScaleformMovieMethod(minimap, 'SETUP_HEALTH_ARMOUR')
            ScaleformMovieMethodAddParamInt(3)
            EndScaleformMovieMethod()
            Wait(0)
        end
    end)
end
