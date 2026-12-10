-- ============================================================================================
--  aip_deploy - Outil du VPS de test (pas une ressource à vendre)
--  Le script de synchronisation du VPS écrit dans queue.txt le nom des ressources mises à jour
--  depuis GitHub. Cette ressource lit ce fichier et les redémarre (refresh + ensure).
--  Sur un serveur sans ce script (ton PC), queue.txt n'existe jamais : la ressource ne fait rien.
-- ============================================================================================
local queue = GetResourcePath(GetCurrentResourceName()) .. '/queue.txt'

print('^2[aip_deploy] Prêt : les ressources envoyées sur GitHub seront redémarrées automatiquement.^0')

CreateThread(function()
    while true do
        Wait(3000)
        local file = io.open(queue, 'r')
        if file then
            local content = file:read('a') or ''
            file:close()
            os.remove(queue)
            local names, seen = {}, {}
            for name in content:gmatch('[^\r\n]+') do
                name = name:gsub('%s', '')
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
