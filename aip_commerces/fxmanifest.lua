fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_commerces'
author 'Aipickk'
description 'Player-owned shops for Qbox / QBCore / ESX - Commerces tenus par les joueurs'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/init.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/main.lua',
    'client/admin.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'server/main.lua',
}

files {
    'config.lua',
    'locales/*.json',
}

-- EN: ox_target or qb-target is also required (see README) / FR : ox_target ou qb-target est aussi nécessaire (voir README)
dependencies {
    '/onesync',
    'ox_lib',
    'oxmysql',
    'ox_inventory',
}

-- EN: Files left readable and editable by buyers / FR : Fichiers laissés lisibles et modifiables par les acheteurs
escrow_ignore {
    'config.lua',
    'bridge/*.lua',
    'locales/*.json',
    'data/*',
    'install/*',
}
