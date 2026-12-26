fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'zxc_roundabout'
author 'zxcaotic'
description 'A playground roundabout: friends push, riders hold on until they fly off'
version '1.0.0'

shared_scripts {
    'config.lua',
    'shared/locale.lua',
    'shared/spin.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/kit.lua',
    'client/places.lua',
    'client/platform.lua',
    'client/camera.lua',
    'client/dizzy.lua',
    'client/rider.lua',
    'client/pusher.lua',
    'client/main.lua',
}

server_scripts {
    'bridge/server.lua',
    'server/places.lua',
    'server/main.lua',
    'server/version.lua',
}

ui_page 'web/index.html'
data_file 'DLC_ITYP_REQUEST' 'stream/zxc_roundabout.ytyp'

files {
    'locales/*.json',
    'web/index.html',
    'web/style.css',
    'web/js/*.js',
    'web/fonts/*',
    'web/sounds/*.ogg',
    'stream/zxc_roundabout.ytyp',
}

dependencies {
    '/onesync',
    '/server:7290',
}
