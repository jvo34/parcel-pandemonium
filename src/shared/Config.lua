local Config = {}

Config.Company = {
    Name = "YeetEx",
    Slogan = "If it fits, it ships.",
    GameTitle = "Parcel Pandemonium: Special Delivery",
}

Config.Economy = {
    StartingMoney = 100,
    StartingReputation = 0,
    BaseComboMultiplier = 1,
    ComboStep = 0.1,
    MaxComboMultiplier = 2.5,
    MaxSquadMultiplier = 1.25,
}

Config.Delivery = {
    BaseTimeSeconds = 90,
    MinTimeSeconds = 40,
    AcceptCooldownSeconds = 1,
    DestinationReachDistance = 14,
    MarkerHeight = 8,
}

Config.Chaos = {
    TickSeconds = 15,
    BaseIncreasePerTick = 4,
    DeliverySuccessIncrease = 3,
    DeliveryFailIncrease = 2,
    EventCheckBaseChance = 0.2,
    EventCheckMaxChance = 0.9,
    MeterMax = 100,
}

Config.Player = {
    BaseWalkSpeed = 16,
    BaseJumpPower = 50,
}

Config.Vehicles = {
    SpawnCooldownSeconds = 6,
    LifetimeSeconds = 90,
    BaseMaxSpeed = 36,
    TurboMaxSpeed = 52,
    HoverMaxSpeed = 64,
}

Config.Telemetry = {
    FlushIntervalSeconds = 60,
}

Config.Squads = {
    NearbyDistance = 120,
    BaseBonus = 1.1,
    AdditionalMemberBonus = 0.05,
}

Config.Remotes = {
    RequestAcceptDelivery = "RequestAcceptDelivery",
    RequestPurchaseUpgrade = "RequestPurchaseUpgrade",
    RequestSpawnVehicle = "RequestSpawnVehicle",
    RequestPurchaseCosmetic = "RequestPurchaseCosmetic",
    RequestEquipCosmetic = "RequestEquipCosmetic",
    RequestToggleSquadMode = "RequestToggleSquadMode",
    RequestSetDeliveryRegion = "RequestSetDeliveryRegion",
    DeliveryAssigned = "DeliveryAssigned",
    DeliveryResolved = "DeliveryResolved",
    PlayerDataUpdated = "PlayerDataUpdated",
    ChaosUpdated = "ChaosUpdated",
    Notification = "Notification",
    RegionUnlocked = "RegionUnlocked",
    WaypointUpdated = "WaypointUpdated",
    VehicleSpawned = "VehicleSpawned",
    SquadStatusUpdated = "SquadStatusUpdated",
}

return Config
