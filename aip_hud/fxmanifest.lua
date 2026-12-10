fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'aip_hud'
author 'Aipickk'
description 'HUD minimaliste et personnalisable pour Qbox / Minimal, customizable HUD for Qbox'
version '1.0.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'client/main.lua',
}

ui_page 'html/index.html'

files {
    'config.lua',
    'locales/*.json',
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'ox_lib',
    'qbx_core',
}
