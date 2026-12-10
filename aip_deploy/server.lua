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
