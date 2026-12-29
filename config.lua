return {
    TriggerChance = 40, -- chance when violence event happens
    PerPedChance = 45, -- chance per nearby candidate ped
    ForceOneChance = 35, -- if none rolled, chance to force nearest responder
    CooldownMs = 12000,

    SearchRadius = 35.0,
    MaxResponders = 3,
    RequireLineOfSight = true,
    OnlyHumanPeds = true,

    ScanAfterShots = true,
    ShotScanIntervalMs = 500,

    NotifyPlayer = true,
    ResponderWeapons = {
        `WEAPON_PISTOL`,
        `WEAPON_COMBATPISTOL`,
        `WEAPON_MICROSMG`,
    },
    WeaponAmmo = 120,

    BlockedRelationshipGroups = {
        [`COP`] = true,
        [`ARMY`] = true,
        [`SECURITY_GUARD`] = true
    }
}
