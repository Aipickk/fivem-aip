-- ============================================================================================
--  aip_deploy - Outil du VPS de test (pas une ressource à vendre)
--  Le script de synchronisation du VPS écrit dans queue.txt le nom des ressources mises à jour
--  depuis GitHub. Cette ressource lit ce fichier et les redémarre (refresh + ensure).
--  Sur un serveur sans ce script (ton PC), queue.txt n'existe jamais : la ressource ne fait rien.
-- ============================================================================================
local queue = GetResourcePath(GetCurrentResourceName()) .. '/queue.txt'

local resName = GetCurrentResourceName()
local principal = 'resource.' .. resName

-- Vérifie que la ressource a le droit d'utiliser refresh / ensure (sinon « Access denied » silencieux)
local function hasRights()
    return IsPrincipalAceAllowed(principal, 'command.refresh') and IsPrincipalAceAllowed(principal, 'command.ensure')
end

local function warnRights()
    print(('^1[aip_deploy] Droits manquants / Missing permissions. Ajoute dans server.cfg / Add to server.cfg :^0\n  add_ace %s command.refresh allow\n  add_ace %s command.ensure allow'):format(principal, principal))
end

if hasRights() then
    print('^2[aip_deploy] Prêt : les ressources envoyées sur GitHub seront redémarrées automatiquement.^0')
else
    warnRights()
end

local warned = false

CreateThread(function()
    while true do
        Wait(3000)
        local file = io.open(queue, 'r')
        if file and not hasRights() then
            -- On garde queue.txt : le déploiement sera fait dès que les droits seront ajoutés
            file:close()
            if not warned then warnRights(); warned = true end
        elseif file then
            warned = false
            local content = file:read('a') or ''
            file:close()
            os.remove(queue)
            local names, seen = {}, {}
            for line in content:gmatch('[^\r\n]+') do
                local name = line:gsub('%s', '')
                if name ~= '' and not seen[name] then
                    seen[name] = true
                    names[#names + 1] = name
                end
            end
            if #names > 0 then
                ExecuteCommand('refresh')
                for _, name in ipairs(names) do
                    print(('^3[aip_deploy] Nouvelle version déployée : %s^0'):format(name))
                    ExecuteCommand('ensure ' .. name)
                end
            end
        end
    end
end)

-- Envoi unique des données placées sur le PC (seed.json) : écrit seulement les fichiers absents du serveur
CreateThread(function()
    local raw = LoadResourceFile(resName, 'seed.json')
    local seed = raw and json.decode(raw)
    if type(seed) ~= 'table' then return end
    for path, content in pairs(seed) do
        local res, file = path:match('^([^/]+)/(.+)$')
        if res and GetResourceState(res) ~= 'missing' then
            local tries = 0
            while GetResourceState(res) ~= 'started' and tries < 120 do
                Wait(500)
                tries = tries + 1
            end
            local current = LoadResourceFile(res, file)
            if not current or #current:gsub('%s', '') <= 2 then
                if SaveResourceFile(res, file, content, -1) then
                    print(('^3[aip_deploy] Données envoyées : %s^0'):format(path))
                    ExecuteCommand('ensure ' .. res)
                end
            else
                print(('^2[aip_deploy] Données déjà présentes, conservées : %s^0'):format(path))
            end
        end
    end
end)
