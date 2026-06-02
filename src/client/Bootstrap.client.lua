local Players = game:GetService("Players")
local LogService = game:GetService("LogService")

local player = Players.LocalPlayer
while not player do
    task.wait()
    player = Players.LocalPlayer
end

local playerGui = player:WaitForChild("PlayerGui")

local function setSafeAttribute(instance, key, value)
    if not instance then
        return
    end

    pcall(function()
        instance:SetAttribute(key, value)
    end)
end

setSafeAttribute(playerGui, "BootstrapStage", "runner-start")
setSafeAttribute(player, "BootstrapStage", "runner-start")

local latestBootstrapMessage = nil
local messageConnection = LogService.MessageOut:Connect(function(message, messageType)
    if messageType == Enum.MessageType.MessageError and string.find(message, "BootstrapMain", 1, true) then
        latestBootstrapMessage = message
    end
end)

local ok, bootstrapErr = pcall(function()
    local module = script.Parent:WaitForChild("BootstrapMain")
    require(module)
end)

if messageConnection then
    messageConnection:Disconnect()
end

if ok then
    setSafeAttribute(playerGui, "BootstrapStage", "runner-complete")
    setSafeAttribute(player, "BootstrapStage", "runner-complete")
else
    local errText = latestBootstrapMessage or tostring(bootstrapErr)
    setSafeAttribute(playerGui, "BootstrapStage", "runner-error")
    setSafeAttribute(player, "BootstrapStage", "runner-error")
    setSafeAttribute(playerGui, "BootstrapError", errText)
    setSafeAttribute(player, "BootstrapError", errText)
    warn("[ParcelPandemonium] Client bootstrap failed:", errText)
end
