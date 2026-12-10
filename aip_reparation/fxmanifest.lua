fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_reparation'
author 'Aipickk'
description 'Kits de réparation de véhicules pour Qbox / Vehicle repair kits for Qbox'
version '1.0.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

files {
    'config.lua',
    'locales/*.json',
}

dependencies {
    'ox_lib',
    'ox_inventory',
    'ox_target',
    'qbx_core',
}
