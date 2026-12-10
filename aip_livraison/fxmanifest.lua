fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_livraison'
author 'Aipickk'
description 'Métier de livreur de colis pour Qbox / Parcel delivery job for Qbox'
version '1.1.0'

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
    'ox_target',
    'qbx_core',
    'aip_service',
}
