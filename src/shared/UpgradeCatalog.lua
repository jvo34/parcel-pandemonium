local UpgradeCatalog = {
    {
        Id = "Rollerblades",
        DisplayName = "Rollerblades",
        Cost = 250,
        Type = "Movement",
        WalkSpeedMultiplier = 1.15,
    },
    {
        Id = "RocketSkates",
        DisplayName = "Rocket Skates",
        Cost = 800,
        Type = "Movement",
        WalkSpeedMultiplier = 1.35,
    },
    {
        Id = "Hoverboard",
        DisplayName = "Hoverboard",
        Cost = 1600,
        Type = "Movement",
        WalkSpeedMultiplier = 1.55,
    },
    {
        Id = "DeliveryDrone",
        DisplayName = "Delivery Assistant Drone",
        Cost = 2200,
        Type = "Convenience",
    },
    {
        Id = "PackageCannon",
        DisplayName = "Package Cannon",
        Cost = 3200,
        Type = "Special",
    },
    {
        Id = "TurboVan",
        DisplayName = "Turbo Van",
        Cost = 4200,
        Type = "Vehicle",
    },
    {
        Id = "HoverVan",
        DisplayName = "Hover Van",
        Cost = 6500,
        Type = "Vehicle",
    },
    {
        Id = "ExtraDeliverySlot",
        DisplayName = "Extra Delivery Slot",
        Cost = 2800,
        Type = "Convenience",
    },

    -- ── Movement upgrades ──────────────────────────────────────────────────
    {
        Id = "Skateboard",
        DisplayName = "Skateboard",
        Description = "Four wheels. Zero dignity.",
        Cost = 150,
        Type = "Movement",
        WalkSpeedMultiplier = 1.2,
    },
    {
        Id = "Bike",
        DisplayName = "Delivery Bike",
        Description = "Cardio and cargo. Name a more iconic duo.",
        Cost = 350,
        Type = "Movement",
        WalkSpeedMultiplier = 1.38,
    },

    -- ── Spawnable vehicles ────────────────────────────────────────────────
    {
        Id = "Motorbike",
        DisplayName = "YeetEx Motorbike",
        Description = "Faster than the van. Fewer cup holders.",
        Cost = 1800,
        Type = "Vehicle",
    },
    {
        Id = "MuscleCar",
        DisplayName = "Muscle Car",
        Description = "Zero MPG. Maximum intimidation.",
        Cost = 3600,
        Type = "Vehicle",
    },
    {
        Id = "SportsCar",
        DisplayName = "Sports Car",
        Description = "The one your insurance agent warned you about.",
        Cost = 5500,
        Type = "Vehicle",
    },
}

return UpgradeCatalog
