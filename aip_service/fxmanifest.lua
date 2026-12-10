fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_service'
author 'Aipickk'
description 'Points des métiers : service, gestion, coffre, comptoir, garage, vestiaire / Job points'
version '1.2.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/main.lua',
}

server_scripts {
    '@qbx_core/modules/lib.lua',
    'server/main.lua',
}

files {
    'config.lua',
    'locales/*.json',
}

dependencies {
    'ox_lib',
    'ox_target',
    'ox_inventory',
    'qbx_core',
    'qbx_vehiclekeys',
}
