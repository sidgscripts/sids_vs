local spawnedVehicle = nil
local lastSpawnTime = 0

-- Command for menu
RegisterCommand('spawnveh', function()
    openSpawnerMenu()
end, false)

-- Keybind for menu (players can change via FiveM keybind settings)
RegisterKeyMapping('spawnveh', 'Open Vehicle Spawner Menu', 'keyboard', Config.DefaultKey)

-- Open ox_lib menu
function openSpawnerMenu()
    local options = {}

    for _, veh in pairs(Config.AllowedVehicles) do
        options[#options + 1] = {
            title = veh.label,
            description = "Spawn " .. veh.label,
            icon = "car",
            onSelect = function()
                trySpawnVehicle(veh.model)
            end
        }
    end

    if spawnedVehicle and DoesEntityExist(spawnedVehicle) then
        options[#options + 1] = {
            title = "🗑️ Delete Spawned Vehicle",
            description = "Delete your current spawned vehicle",
            icon = "trash",
            onSelect = function()
                deleteSpawnedVehicle()
            end
        }
    end

    lib.registerContext({
        id = 'vehicle_spawner_menu',
        title = 'Vehicle Spawner',
        options = options
    })

    lib.showContext('vehicle_spawner_menu')
end

-- Cooldown + trigger spawn
function trySpawnVehicle(model)
    local currentTime = GetGameTimer() / 1000
    if currentTime - lastSpawnTime < Config.SpawnCooldown then
        local remaining = math.ceil(Config.SpawnCooldown - (currentTime - lastSpawnTime))
        lib.notify({
            title = 'Vehicle Spawner',
            description = 'Please wait ' .. remaining .. 's before spawning another vehicle.',
            type = 'error'
        })
        return
    end

    TriggerServerEvent('vehicle_spawner:spawnVehicle', model)
    lastSpawnTime = currentTime
end

-- Spawn vehicle properly on ground
RegisterNetEvent('vehicle_spawner:spawn', function(model)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local spawnDistance = Config.SpawnDistance or 4.0

    -- Get position in front of player
    local spawnPos = coords + (forward * spawnDistance)
    local heading = GetEntityHeading(ped)

    -- Use raycast to detect correct ground level
    local zSpawn = getGroundZ(spawnPos.x, spawnPos.y, spawnPos.z + 10.0)
    if zSpawn then
        spawnPos = vector3(spawnPos.x, spawnPos.y, zSpawn + 0.3)
    end

    -- Resolve model hash and validate
    local modelHash = (type(model) == 'number' and model) or (joaat and joaat(model) or GetHashKey(model))
    if not IsModelInCdimage(modelHash) or not IsModelAVehicle(modelHash) then
        lib.notify({
            title = 'Vehicle Spawner',
            description = ("Model '%s' is not a valid vehicle"):format(tostring(model)),
            type = 'error'
        })
        return
    end

    -- Ensure model is loaded
    local ok = lib.requestModel(modelHash, 10000)
    if not ok then
        lib.notify({
            title = 'Vehicle Spawner',
            description = ("Failed to load model '%s'"):format(tostring(model)),
            type = 'error'
        })
        return
    end

    if spawnedVehicle and DoesEntityExist(spawnedVehicle) then
        DeleteVehicle(spawnedVehicle)
        spawnedVehicle = nil
    end

    local veh = CreateVehicle(modelHash, spawnPos.x, spawnPos.y, spawnPos.z, heading, true, false)
    if not veh or veh == 0 then
        lib.notify({
            title = 'Vehicle Spawner',
            description = 'CreateVehicle failed. Check model and streaming.',
            type = 'error'
        })
        SetModelAsNoLongerNeeded(modelHash)
        return
    end

    SetVehicleOnGroundProperly(veh)
    SetVehicleNumberPlateText(veh, 'SPAWNED')
    SetEntityAsMissionEntity(veh, true, true)
    spawnedVehicle = veh
    SetModelAsNoLongerNeeded(modelHash)

    -- Warp player into driver's seat
    SetPedIntoVehicle(ped, veh, -1)

    lib.notify({
        title = 'Vehicle Spawner',
        description = 'You spawned a ' .. tostring(model),
        type = 'success'
    })
end)

-- Helper function for ground raycast (like txCar)
function getGroundZ(x, y, startZ)
    local rayHandle = StartExpensiveSynchronousShapeTestLosProbe(x, y, startZ, x, y, startZ - 1000.0, 1, 0, 4)
    local _, hit, endCoords = GetShapeTestResult(rayHandle)
    if hit then
        return endCoords.z
    else
        return nil
    end
end

-- Delete spawned vehicle
function deleteSpawnedVehicle()
    if spawnedVehicle and DoesEntityExist(spawnedVehicle) then
        DeleteVehicle(spawnedVehicle)
        spawnedVehicle = nil
        lib.notify({
            title = 'Vehicle Spawner',
            description = 'Your spawned vehicle has been deleted.',
            type = 'success'
        })
    else
        lib.notify({
            title = 'Vehicle Spawner',
            description = 'No vehicle to delete!',
            type = 'error'
        })
    end
end
