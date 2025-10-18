RegisterNetEvent('vehicle_spawner:spawnVehicle', function(model)
    local src = source
    local allowed = false

    for _, veh in pairs(Config.AllowedVehicles) do
        if veh.model == model then
            allowed = true
            break
        end
    end

    if not allowed then
        print(("⚠️ Player %s tried to spawn unauthorized vehicle: %s"):format(src, model))
        return
    end

    TriggerClientEvent('vehicle_spawner:spawn', src, model)
end)