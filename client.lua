local Config = require 'config'

local retaliationGroupHash = 0
local lastTrigger = 0
math.randomseed(GetGameTimer())

local function notify(msg, msgType)
    if not Config.NotifyPlayer then return end
    lib.notify({
        title = 'NPC Reaktion',
        description = msg,
        type = msgType or 'inform'
    })
end

local function setupRelationshipGroup()
    retaliationGroupHash = AddRelationshipGroup('PVP_RETALIATION')
    if not retaliationGroupHash or retaliationGroupHash == 0 then
        retaliationGroupHash = joaat('PVP_RETALIATION')
    end

    SetRelationshipBetweenGroups(5, retaliationGroupHash, `PLAYER`)
    SetRelationshipBetweenGroups(5, `PLAYER`, retaliationGroupHash)
end

local function isBlockedGroup(ped)
    local groupHash = GetPedRelationshipGroupHash(ped)
    return Config.BlockedRelationshipGroups[groupHash] == true
end

local function isCandidatePed(ped, playerPed, playerCoords)
    if not ped or ped == 0 then return false end
    if ped == playerPed then return false end
    if not DoesEntityExist(ped) then return false end
    if not IsEntityAPed(ped) then return false end
    if IsPedAPlayer(ped) then return false end
    if IsPedDeadOrDying(ped, true) then return false end
    if Config.OnlyHumanPeds and not IsPedHuman(ped) then return false end
    if isBlockedGroup(ped) then return false end

    local coords = GetEntityCoords(ped)
    local dist = #(coords - playerCoords)
    if dist > Config.SearchRadius then return false end

    if Config.RequireLineOfSight and not HasEntityClearLosToEntity(ped, playerPed, 17) then
        return false
    end

    return true, dist
end

local function collectCandidates()
    local playerPed = cache.ped
    if not playerPed or playerPed == 0 then return {} end

    local playerCoords = GetEntityCoords(playerPed)
    local peds = GetGamePool('CPed')
    local candidates = {}

    for i = 1, #peds do
        local ped = peds[i]
        local ok, dist = isCandidatePed(ped, playerPed, playerCoords)
        if ok then
            candidates[#candidates + 1] = { ped = ped, dist = dist }
        end
    end

    table.sort(candidates, function(a, b)
        return a.dist < b.dist
    end)

    return candidates
end

local function giveResponderWeapon(ped)
    local weaponHash = Config.ResponderWeapons[math.random(1, #Config.ResponderWeapons)]
    GiveWeaponToPed(ped, weaponHash, Config.WeaponAmmo, false, true)
    SetCurrentPedWeapon(ped, weaponHash, true)
end

local function engageResponder(ped, playerPed)
    SetPedRelationshipGroupHash(ped, retaliationGroupHash)
    SetPedAsEnemy(ped, true)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 46, true)
    SetPedCombatAbility(ped, 1)
    SetPedCombatMovement(ped, 2)
    SetPedAccuracy(ped, math.random(28, 52))

    giveResponderWeapon(ped)

    if IsPedInAnyVehicle(ped, false) then
        local vehicle = GetVehiclePedIsIn(ped, false)
        if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
            TaskVehicleChase(ped, playerPed)
            return
        end
    end

    TaskCombatPed(ped, playerPed, 0, 16)
end

local function triggerRetaliation(reason)
    local now = GetGameTimer()
    if now - lastTrigger < Config.CooldownMs then return end
    lastTrigger = now

    if math.random(100) > Config.TriggerChance then return end

    local playerPed = cache.ped
    if not playerPed or playerPed == 0 or IsPedDeadOrDying(playerPed, true) then return end

    local candidates = collectCandidates()
    if #candidates == 0 then return end

    local engaged = 0
    for i = 1, #candidates do
        if engaged >= Config.MaxResponders then break end
        if math.random(100) <= Config.PerPedChance then
            engageResponder(candidates[i].ped, playerPed)
            engaged += 1
        end
    end

    if engaged == 0 and math.random(100) <= Config.ForceOneChance then
        engageResponder(candidates[1].ped, playerPed)
        engaged = 1
    end

    if engaged > 0 then
        notify(('Passanten/Fahrer reagieren auf Gewalt (%s).'):format(reason), 'error')
    end
end

AddEventHandler('gameEventTriggered', function(eventName, eventData)
    if eventName ~= 'CEventNetworkEntityDamage' then return end

    local victim = eventData[1]
    local attacker = eventData[2]
    if attacker ~= cache.ped then return end
    if not victim or victim == 0 then return end

    if IsEntityAPed(victim) and not IsPedAPlayer(victim) then
        triggerRetaliation('Angriff auf NPC')
        return
    end

    if IsEntityAVehicle(victim) then
        triggerRetaliation('Angriff auf Fahrzeug')
    end
end)

CreateThread(function()
    setupRelationshipGroup()

    while true do
        if Config.ScanAfterShots and IsPedShooting(cache.ped) then
            triggerRetaliation('Schüsse')
            Wait(Config.ShotScanIntervalMs)
        else
            Wait(200)
        end
    end
end)
