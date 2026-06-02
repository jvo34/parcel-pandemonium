--[[
    GameClient.client.lua
    Waits for player data to load (first PlayerDataUpdated fire),
    then initializes HUD and Shop with the server Config.
    Must run after OnboardingClient finishes.
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player  = Players.LocalPlayer

-- Wait for Config (shared by server and remotes)
local Shared  = ReplicatedStorage:WaitForChild("Shared", 10)
local Config  = Shared and require(Shared:WaitForChild("Config", 20))
if not Config then
    warn("[GameClient] Config not found. HUD and Shop will not load.")
    return
end

-- Wait for player data to confirm server loaded this player
local dataReady = Instance.new("BindableEvent")
local function checkReady(data)
    if data and data.Money ~= nil then
        dataReady:Fire(data)
    end
end

local dataUpdatedRemote = ReplicatedStorage:WaitForChild(Config.Remotes.PlayerDataUpdated, 20)
if not dataUpdatedRemote then
    warn("[GameClient] PlayerDataUpdated remote not found.")
    return
end

local conn
conn = dataUpdatedRemote.OnClientEvent:Connect(function(data)
    conn:Disconnect()
    checkReady(data)
end)

-- Also handle if data fires before we connect (very fast server)
task.delay(4, function()
    dataReady:Fire({})  -- proceed regardless after 4s
end)

dataReady.Event:Wait()

-- Onboarding may still be showing — wait for it to dismiss
local playerGui = player.PlayerGui
local onboardingGui = playerGui:FindFirstChild("ParcelOnboarding")
if onboardingGui then
    local timeout = os.clock() + 120
    while onboardingGui.Parent and onboardingGui.Enabled and os.clock() < timeout do
        task.wait(0.5)
    end
end

-- Load HUD
local HUDMain = require(script.Parent:WaitForChild("HUDMain", 10))
if HUDMain then
    HUDMain:Init(Config)
else
    warn("[GameClient] HUDMain module not found.")
end

-- Load Shop
local ShopClient = require(script.Parent:WaitForChild("ShopClient", 10))
if ShopClient then
    ShopClient:Init(Config)
else
    warn("[GameClient] ShopClient module not found.")
end

print("[GameClient] HUD and Shop loaded.")
