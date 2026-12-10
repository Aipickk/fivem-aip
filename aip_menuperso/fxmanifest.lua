fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_menuperso'
author 'Aipickk'
description 'Menu personnel (F5) pour Qbox / Personal menu (F5) for Qbox'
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
    'qbx_core',
    'ox_inventory',
    'qbx_idcard',
}
