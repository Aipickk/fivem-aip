fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_menujob'
author 'Aipickk'
description 'Menu métier (F6) pour Qbox / Job menu (F6) for Qbox'
version '1.1.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/main.lua',
    'client/jobs/tow.lua',
    'client/jobs/mechanic.lua',
    'client/jobs/livreur.lua',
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
}
