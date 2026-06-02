local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local context = {
    Config = require(Shared:WaitForChild("Config")),
    RegionCatalog = require(Shared:WaitForChild("RegionCatalog")),
    DeliveryCatalog = require(Shared:WaitForChild("DeliveryCatalog")),
    ChaosEvents = require(Shared:WaitForChild("ChaosEvents")),
    NPCDialogue = require(Shared:WaitForChild("NPCDialogue")),
    UpgradeCatalog = require(Shared:WaitForChild("UpgradeCatalog")),
    CosmeticCatalog = require(Shared:WaitForChild("CosmeticCatalog")),
    Services = {},
}

local servicesFolder = script.Parent:WaitForChild("Services")
local serviceOrder = {
    "RemoteService",
    "TelemetryService",
    "PlayerDataService",
    "RegionService",
    "WorldService",
    "MissionBoardService",
    "NPCService",
    "EquipmentService",
    "CosmeticService",
    "SquadService",
    "VehicleService",
    "HazardService",
    "ChaosService",
    "DeliveryService",
}

for _, serviceName in ipairs(serviceOrder) do
    local module = require(servicesFolder:WaitForChild(serviceName))
    context.Services[serviceName] = module
end

for _, serviceName in ipairs(serviceOrder) do
    local service = context.Services[serviceName]
    if service.Init then
        service:Init(context)
    end
end

for _, serviceName in ipairs(serviceOrder) do
    local service = context.Services[serviceName]
    if service.Start then
        service:Start()
    end
end

print("[ParcelPandemonium] Server bootstrap complete.")
