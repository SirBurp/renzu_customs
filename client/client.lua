Citizen.CreateThread(function()
	Framework()
    Wait(2000)
    for k, v in pairs (Config.Customs) do
        local blip = AddBlipForCoord(v.shopcoord.x, v.shopcoord.y, v.shopcoord.z)
        SetBlipSprite (blip, v.Blips.sprite)
        SetBlipDisplay(blip, 4)
        SetBlipScale  (blip, v.Blips.scale)
        SetBlipColour (blip, v.Blips.color)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName("Mechanic Shop: "..k.."")
        EndTextCommandSetBlipName(blip)
    end
    TriggerServerEvent('renzu_customs:loaded')
end)

CreateThread(function()
    Wait(500)
    local mechanicPoints = {}
    for k,v in pairs(Config.Customs) do
        mechanicPoints[k] = {} 
        local point = lib.points.new({
            coords = v.shopcoord,
            distance = v.radius,
            iFeatures = {paintmenu = 0, stockroom = 0, garage_inventory = 0},
            current = k,
            cData = v
            })
        function point:onEnter()
            if Config.InteractiveFeature['paintmenu'] and ShopPermmision(self.current,'paintmenu') then
                local parameters = {
                    coords = self.cData.paintmenu.coord,
                    name = self.current .. '_paintmenu',
                    options = {
                        {
                            label = 'Paint Menu',
                            distance = 1.5,
                            onSelect = function(data)
                                TriggerEvent('renzu_customs:openpaintmenu', self.current)
                            end
                        }
                    }
                }
                self.iFeatures.paintmenu = exports.ox_target:addSphereZone(parameters)
            end
            if Config.InteractiveFeature['stockroom'] and ShopPermmision(self.current,'stockroom') then
                local parameters = {
                    coords = self.cData.stockroom.coord,
                    name = self.current .. '_stockroom',
                    options = {
                        {
                            label = 'Stock Room',
                            distance = 1.5,
                            onSelect = function(data)
                                TriggerEvent('renzu_customs:openstockroom',self.current)
                            end
                        }
                    }
                }
                self.iFeatures.stockroom = exports.ox_target:addSphereZone(parameters)
            end
            if Config.InteractiveFeature['garage_inventory'] and ShopPermmision(self.current,'garage_inventory') then
                local options = {
                    {
                    name = 'renzu_customs:VehicleParts',
                    label = 'Check vehicle parts',
                    distance = 2.5,
                    canInteract = function(entity, distance, coords, name, boneId)
                        if GetVehicleDoorLockStatus(entity) > 1 then return end
                        return true
                    end,
                    onSelect = function(data)
                        TriggerEvent('renzu_customs:vehiclemod',data.entity)
                    end
                    }
                }
                exports.ox_target:addGlobalVehicle(options)
                
                local parameters = {
                    coords = self.cData.garage_inventory.coord,
                    name = self.current .. '_garage_inventory',
                    options = {
                        {
                            label = 'Open garage inventory',
                            distance = 1.5,
                            onSelect = function(data)
                                TriggerEvent('renzu_customs:openinventory',self.current)
                            end
                        },
                        {
                            label = 'Store vehicle parts',
                            distance = 1.5,
                            onSelect = function(data)
                                TriggerEvent('renzu_customs:storemod',self.current,Config.VehicleMod[tostore[1]],tostore[2],false,false,true) -- TODO falla el mod
                            end
                        }
                    }
                }
                self.iFeatures.garage_inventory = exports.ox_target:addSphereZone(parameters)
            end
            TriggerEvent('renzu_customs:ingarage',v,k)
        end
        function point:onExit()
            insidegarage = false
            if Config.InteractiveFeature['paintmenu'] and ShopPermmision(k,'paintmenu') then exports.ox_target:removeZone(self.iFeatures.paintmenu) end
            if Config.InteractiveFeature['stockroom'] and ShopPermmision(k,'stockroom') then exports.ox_target:removeZone(self.iFeatures.stockroom) end
            if Config.InteractiveFeature['garage_inventory'] and ShopPermmision(k,'garage_inventory') then 
                exports.ox_target:removeZone(self.iFeatures.garage_inventory) 
                exports[target]:RemoveGlobalVehicle('renzu_customs:VehicleParts')
            end
        end
        mechanicPoints[k] = point
    end

    --[[ while true do
        for k,v in pairs(Config.Customs) do
            local distance = #(GetEntityCoords(PlayerPedId()) - vector3(v.shopcoord.x,v.shopcoord.y,v.shopcoord.z))
            if distance < v.radius then
                TriggerEvent('renzu_customs:ingarage',v,k)
                while distance < v.radius do
                    distance = #(GetEntityCoords(PlayerPedId()) - vector3(v.shopcoord.x,v.shopcoord.y,v.shopcoord.z))
                    Wait(500)
                end
                TriggerEvent('renzu_popui:closeui')
            else
                insidegarage = false
            end
        end
        Wait(1000)
    end ]]--
end)

Citizen.CreateThread(function()
    Wait(1000)
    if Config.UseCustomEngineUpgrade then
        nextgearhash = `SET_VEHICLE_NEXT_GEAR`
        setcurrentgearhash = `SET_VEHICLE_CURRENT_GEAR`
        local jsonf = LoadResourceFile("renzu_customs","handling.min.json")
        vehiclehandling = json.decode(jsonf)
        while true do
            local vehicle = GetVehiclePedIsIn(PlayerPedId())
            if vehicle ~= 0 and not GetHandlingfromModel(GetEntityModel(vehicle),vehicle) then
                addCustomHandling(vehicle)
            end
            for net,model in pairs(netids) do
                local entity = NetworkGetEntityFromNetworkId(net)
                --print(net,model,NetworkDoesEntityExistWithNetworkId(net),IsEntityAVehicle(NetworkGetEntityFromNetworkId(net)),saved[NetworkGetEntityFromNetworkId(net)])
                if NetworkDoesEntityExistWithNetworkId(net) and IsEntityAVehicle(entity) and saved[entity] ~= model and #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(entity)) < 100 then
                    saved[entity] = model
                    Wait(2000)
                    ForceVehicleEngineAudio(entity, tostring(model))
                end
                if NetworkDoesEntityExistWithNetworkId(net) and IsEntityAVehicle(entity) and model ~= nil and model ~= 'Default' and #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(entity)) < 100 then
                    if NetworkDoesEntityExistWithNetworkId(net) then
                        SetVehicleHandlingSpec(entity,model)
                    end
                end
                --print(saved[entity],NetworkDoesEntityExistWithNetworkId(net),#(GetEntityCoords(PlayerPedId()) - GetEntityCoords(entity)),GetEntityCoords(PlayerPedId()) , GetEntityCoords(entity))
                if not NetworkDoesEntityExistWithNetworkId(net) or #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(entity)) > 150 then
                    saved[entity] = nil
                    --netids[net] = nil     
                end
            end
            Wait(1000)
        end
    end
end)

Citizen.CreateThread(function()
    Wait(1000)
    if Config.UseCustomTireUpgrade then
        while true do
            local vehicle = GetVehiclePedIsIn(PlayerPedId())
            if vehicle ~= 0 and not GetHandlingfromModel(GetEntityModel(vehicle),vehicle) then
                addCustomHandling(vehicle)
            end
            if vehicle ~= 0 then
                local plate = GetVehicleNumberPlateText(vehicle)
                if customtire[plate] and customtire ~= 'Default' then
                    local tire = Config.VehicleMod['custom_tires'].list[customtire[plate]]
                    local default = GetHandlingfromModel(GetEntityModel(vehicle),vehicle)
                    SetVehicleHandlingFloat(vehicle , "CHandlingData", "fLowSpeedTractionLossMult", default.fLowSpeedTractionLossMult * tire.fLowSpeedTractionLossMult  + 0.0) -- self.start burnout less = traction
                    SetVehicleHandlingFloat(vehicle , "CHandlingData", "fTractionLossMult", default.fTractionLossMult * tire.fTractionLossMult  + 0.0)  -- asphalt mud less = traction
                    SetVehicleHandlingFloat(vehicle , "CHandlingData", "fTractionCurveMin", default.fTractionCurveMin * tire.fTractionCurveMin  + 0.0) -- accelaration grip
                    SetVehicleHandlingFloat(vehicle , "CHandlingData", "fTractionCurveMax", default.fTractionCurveMax * tire.fTractionCurveMax  + 0.0) -- cornering grip
                    SetVehicleHandlingFloat(vehicle , "CHandlingData", "fTractionCurveLateral", default.fTractionCurveLateral * tire.fTractionCurveLateral  + 0.0) -- curve lateral grip
                end
            end
            Wait(1000)
        end
    end
end)

Citizen.CreateThread(function()
    Wait(1000)
    if Config.UseCustomTurboUpgrade then
        while true do
            local vehicle = GetVehiclePedIsIn(PlayerPedId())
            if vehicle ~= 0 then
                local plate = GetVehicleNumberPlateText(vehicle)
                if customturbo[plate] then
                    local turbo = Config.VehicleMod['custom_turbo'].list[customturbo[plate]]
                    local default = {fDriveInertia = GetVehicleHandlingFloat(vehicle , "CHandlingData","fDriveInertia"), fInitialDriveForce = GetVehicleHandlingFloat(vehicle , "CHandlingData","fInitialDriveForce")}
                    ToggleVehicleMod(vehicle,18,true)
                    local sound = false
                    local soundofnitro = nil
                    local customized = false
                    local boost = 0
                    local oldgear = 1
                    local cd = 0
                    local rpm = GetVehicleCurrentRpm(vehicle)
                    local gear = GetVehicleCurrentGear(vehicle)
                    local maxvol = 0.4
                    while customturbo[plate] ~= nil and customturbo[plate] ~= 'Default' do

                        if sound and not IsControlPressed(1, 32) or IsControlPressed(1, 32) and rpm > 0.8 and oldgear ~= gear then
                            StopSound(soundofnitro)
                            ReleaseSoundId(soundofnitro)
                            sound = false
                            local table = {
                                ['file'] = customturbo[plate],
                                ['volume'] = maxvol * (boost / turbo.Power),
                                ['coord'] = GetEntityCoords(PlayerPedId())
                            }
                            if GetVehicleTurboPressure(vehicle) >= turbo.Power and cd >= 1000 and Config.useturbosound then
                                if Config.turbosoundSync then
                                    TriggerServerEvent('renzu_customs:soundsync',table)
                                else
                                    SendNUIMessage({
                                        type = "playsound",
                                        content = table
                                    })
                                end
                                cd = 0
                            end
                            --SetVehicleHandlingFloat(vehicle , "CHandlingData", "fDriveInertia", tonumber(default.fDriveInertia))
                            --SetVehicleHandlingFloat(vehicle , "CHandlingData", "fInitialDriveForce", tonumber(default.fInitialDriveForce))
                            boost = 0
                            oldgear = gear
                        end
                        if IsControlPressed(0, 32) then
                            if turbo.Torque > boost then
                                boost = boost + 0.01
                            end
                            cd = cd + 10
                            rpm = GetVehicleCurrentRpm(vehicle)
                            gear = GetVehicleCurrentGear(vehicle)
                            SetVehicleTurboPressure(vehicle , boost + turbo.Power * rpm)
                            if GetVehicleTurboPressure(vehicle) >= turbo.Power then
                                --print(GetVehicleTurboPressure(vehicle),(turbo.fDriveInertia * GetVehicleTurboPressure(vehicle)))
                                SetVehicleCheatPowerIncrease(vehicle,turbo.Power * GetVehicleTurboPressure(vehicle))
                                --SetVehicleHandlingFloat(vehicle , "CHandlingData", "fDriveInertia", tonumber(default.fDriveInertia) + (turbo.fDriveInertia * rpm))
                                --SetVehicleHandlingFloat(vehicle , "CHandlingData", "fInitialDriveForce", tonumber(default.fInitialDriveForce) + (turbo.fInitialDriveForce * rpm))
                            end
                            if not sound then
                                soundofnitro = PlaySoundFromEntity(GetSoundId(), "Flare", vehicle , "DLC_HEISTS_BIOLAB_FINALE_SOUNDS", 0, 0)
                                sound = true
                            end
                        else
                            boost = 0
                            vehicle = GetVehiclePedIsIn(PlayerPedId())
                            if customturbo[plate] == 'Default' then
                                break
                            end
                            turbo = Config.VehicleMod['custom_turbo'].list[customturbo[plate]]
                            if vehicle == 0 then
                                break
                            end
                            Wait(500)
                        end
                        Wait(7)
                        customized = true
                    end
                    if customized then
                        --SetVehicleHandlingFloat(GetVehiclePedIsIn(PlayerPedId(),true) , "CHandlingData", "fDriveInertia", tonumber(default.fDriveInertia))
                        --SetVehicleHandlingFloat(GetVehiclePedIsIn(PlayerPedId(),true) , "CHandlingData", "fInitialDriveForce", tonumber(default.fInitialDriveForce))
                        Wait(1000)
                    end
                end
            end
            Wait(100)
        end
    end
end)