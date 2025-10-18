fx_version 'cerulean'
game 'gta5'

author 'Sid G'
description 'Standalone Vehicle Spawner with txCar-style ground spawn, ox_lib, keybind, cooldown, delete'
version '1.5.0'

lua54 'yes'

dependency 'ox_lib'

shared_script '@ox_lib/init.lua'
shared_script 'config.lua'

client_script 'client.lua'
server_script 'server.lua'
