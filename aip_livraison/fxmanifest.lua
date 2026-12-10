fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_livraison'
author 'Aipickk'
description 'Parcel delivery job for Qbox / QBCore / ESX - Métier de livreur de colis'
version '2.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/init.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/main.lua',
    'client/depot.lua',
    'client/admin.lua',
}

server_scripts {
    'bridge/server.lua',
    'server/main.lua',
    'server/admin.lua',
}

files {
    'config.lua',
    'locales/*.json',
}

-- EN: ox_target or qb-target is also required (see README) / FR : ox_target ou qb-target est aussi nécessaire (voir README)
dependencies {
    '/onesync',
    'ox_lib',
}

-- EN: Files left readable and editable by buyers / FR : Fichiers laissés lisibles et modifiables par les acheteurs
escrow_ignore {
    'config.lua',
    'bridge/*.lua',
    'locales/*.json',
    'data/*',
    'install/*',
}

dependency '/assetpacks'