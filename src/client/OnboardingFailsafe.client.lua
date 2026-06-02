local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
while not player do
    task.wait()
    player = Players.LocalPlayer
end

local playerGui = player:WaitForChild("PlayerGui")

local fallbackMenuGui = nil
local emergencyGui = nil

local function setSafeAttribute(instance, key, value)
    if not instance then
        return
    end

    pcall(function()
        instance:SetAttribute(key, value)
    end)
end

local function getSafeAttribute(instance, key)
    if not instance then
        return nil
    end

    local ok, value = pcall(function()
        return instance:GetAttribute(key)
    end)
    if ok then
        return value
    end

    return nil
end

local function setOnboardingDismissed(value)
    setSafeAttribute(playerGui, "OnboardingDismissed", value)
    setSafeAttribute(player, "OnboardingDismissed", value)
end

local function getBootstrapStage()
    local stage = getSafeAttribute(playerGui, "BootstrapStage")
    if stage == nil then
        stage = getSafeAttribute(player, "BootstrapStage")
    end
    return stage
end

local function getBootstrapError()
    local errText = getSafeAttribute(playerGui, "BootstrapError")
    if errText == nil then
        errText = getSafeAttribute(player, "BootstrapError")
    end
    return errText
end

local function getOnboardingGui()
    return playerGui:FindFirstChild("YeetExOnboarding")
end

local function getWelcomeOverlay(onboardingGui)
    if not onboardingGui then
        return nil
    end
    return onboardingGui:FindFirstChild("WelcomeOverlay")
end

local function isMainMenuVisible()
    local onboardingGui = getOnboardingGui()
    local overlay = getWelcomeOverlay(onboardingGui)
    return onboardingGui ~= nil and onboardingGui.Enabled and overlay ~= nil and overlay.Visible
end

local function ensureFallbackMenu(reasonText)
    if fallbackMenuGui then
        fallbackMenuGui.Enabled = true
        local reasonLabel = fallbackMenuGui:FindFirstChild("Panel") and fallbackMenuGui.Panel:FindFirstChild("Reason")
        if reasonLabel and reasonLabel:IsA("TextLabel") then
            reasonLabel.Text = reasonText
        end
        return
    end

    fallbackMenuGui = Instance.new("ScreenGui")
    fallbackMenuGui.Name = "YeetExFallbackMenu"
    fallbackMenuGui.ResetOnSpawn = false
    fallbackMenuGui.IgnoreGuiInset = true
    fallbackMenuGui.DisplayOrder = 3600
    fallbackMenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    fallbackMenuGui.Enabled = true
    fallbackMenuGui.Parent = playerGui

    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
    backdrop.BackgroundTransparency = 0.2
    backdrop.BorderSizePixel = 0
    backdrop.Parent = fallbackMenuGui

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.fromOffset(640, 330)
    panel.BackgroundColor3 = Color3.fromRGB(15, 22, 35)
    panel.BorderSizePixel = 0
    panel.Parent = backdrop

    local panelCorner = Instance.new("UICorner")
    panelCorner.CornerRadius = UDim.new(0, 14)
    panelCorner.Parent = panel

    local panelStroke = Instance.new("UIStroke")
    panelStroke.Color = Color3.fromRGB(88, 212, 255)
    panelStroke.Transparency = 0.2
    panelStroke.Parent = panel

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -24, 0, 64)
    title.Position = UDim2.new(0, 12, 0, 12)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 34
    title.TextColor3 = Color3.fromRGB(255, 214, 121)
    title.Text = "Parcel Pandemonium"
    title.Parent = panel

    local subtitle = Instance.new("TextLabel")
    subtitle.BackgroundTransparency = 1
    subtitle.Size = UDim2.new(1, -24, 0, 30)
    subtitle.Position = UDim2.new(0, 12, 0, 76)
    subtitle.Font = Enum.Font.GothamBold
    subtitle.TextSize = 18
    subtitle.TextColor3 = Color3.fromRGB(187, 228, 255)
    subtitle.Text = "Special Delivery"
    subtitle.Parent = panel

    local reason = Instance.new("TextLabel")
    reason.Name = "Reason"
    reason.BackgroundTransparency = 1
    reason.Size = UDim2.new(1, -24, 0, 70)
    reason.Position = UDim2.new(0, 12, 0, 118)
    reason.Font = Enum.Font.Gotham
    reason.TextSize = 14
    reason.TextWrapped = true
    reason.TextColor3 = Color3.fromRGB(214, 225, 239)
    reason.Text = reasonText
    reason.Parent = panel

    local startButton = Instance.new("TextButton")
    startButton.Size = UDim2.new(0.62, -6, 0, 44)
    startButton.Position = UDim2.new(0, 12, 1, -56)
    startButton.BackgroundColor3 = Color3.fromRGB(0, 164, 109)
    startButton.BorderSizePixel = 0
    startButton.Font = Enum.Font.GothamBold
    startButton.TextSize = 16
    startButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    startButton.Text = "Start Delivery Shift"
    startButton.Parent = panel

    local startCorner = Instance.new("UICorner")
    startCorner.CornerRadius = UDim.new(0, 10)
    startCorner.Parent = startButton

    local closeButton = Instance.new("TextButton")
    closeButton.Size = UDim2.new(0.38, -6, 0, 44)
    closeButton.Position = UDim2.new(0.62, 0, 1, -56)
    closeButton.BackgroundColor3 = Color3.fromRGB(41, 56, 78)
    closeButton.BorderSizePixel = 0
    closeButton.Font = Enum.Font.GothamBold
    closeButton.TextSize = 15
    closeButton.TextColor3 = Color3.fromRGB(225, 234, 244)
    closeButton.Text = "Close"
    closeButton.Parent = panel

    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 10)
    closeCorner.Parent = closeButton

    startButton.Activated:Connect(function()
        setOnboardingDismissed(true)
        fallbackMenuGui.Enabled = false
        emergencyGui.Enabled = false
    end)

    closeButton.Activated:Connect(function()
        fallbackMenuGui.Enabled = false
        emergencyGui.Enabled = false
    end)
end

local function forceMainMenuVisible()
    setOnboardingDismissed(false)

    local onboardingGui = getOnboardingGui()
    if not onboardingGui then
        local stage = getBootstrapStage()
        local bootstrapError = getBootstrapError()
        local suffix = ""
        if bootstrapError and tostring(bootstrapError) ~= "" then
            suffix = " Error: " .. tostring(bootstrapError)
        end
        local reason = string.format(
            "Bootstrap onboarding UI is missing. Bootstrap stage: %s. Showing fallback menu.%s",
            tostring(stage),
            suffix
        )
        ensureFallbackMenu(reason)
        return true
    end

    onboardingGui.Enabled = true
    onboardingGui.DisplayOrder = 3500

    local overlay = getWelcomeOverlay(onboardingGui)
    if not overlay then
        return false, "Welcome overlay is missing from onboarding UI."
    end

    overlay.Visible = true

    local card = overlay:FindFirstChild("WelcomeCard")
    local pageRoot = card and card:FindFirstChild("PageRoot")
    if pageRoot then
        local landingPage = pageRoot:FindFirstChild("LandingPage")
        local missionPage = pageRoot:FindFirstChild("MissionPage")
        local briefingPage = pageRoot:FindFirstChild("BriefingPage")

        if landingPage and missionPage and briefingPage then
            landingPage.Visible = true
            missionPage.Visible = false
            briefingPage.Visible = false
        end
    end

    local hudGui = playerGui:FindFirstChild("YeetExHUD")
    if hudGui and hudGui:IsA("ScreenGui") then
        hudGui.Enabled = true
    end

    return true
end

emergencyGui = Instance.new("ScreenGui")
emergencyGui.Name = "YeetExEmergencyMenu"
emergencyGui.ResetOnSpawn = false
emergencyGui.IgnoreGuiInset = true
emergencyGui.DisplayOrder = 3000
emergencyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
emergencyGui.Enabled = false
emergencyGui.Parent = playerGui

local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(20, 3, 3)
backdrop.BackgroundTransparency = 0.2
backdrop.BorderSizePixel = 0
backdrop.Parent = emergencyGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(520, 230)
panel.BackgroundColor3 = Color3.fromRGB(49, 12, 12)
panel.BorderSizePixel = 0
panel.Parent = backdrop

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(255, 120, 120)
panelStroke.Transparency = 0.2
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, -24, 0, 60)
title.Position = UDim2.new(0, 12, 0, 12)
title.Font = Enum.Font.GothamBold
title.TextSize = 22
title.TextWrapped = true
title.TextColor3 = Color3.fromRGB(255, 226, 226)
title.Text = "Main menu recovery mode"
title.Parent = panel

local body = Instance.new("TextLabel")
body.BackgroundTransparency = 1
body.Size = UDim2.new(1, -24, 0, 52)
body.Position = UDim2.new(0, 12, 0, 72)
body.Font = Enum.Font.Gotham
body.TextSize = 14
body.TextWrapped = true
body.TextColor3 = Color3.fromRGB(255, 214, 214)
body.Text = "The normal menu did not show. Use Force Open Main Menu to recover it now."
body.Parent = panel

local forceButton = Instance.new("TextButton")
forceButton.Size = UDim2.new(0.62, -6, 0, 40)
forceButton.Position = UDim2.new(0, 12, 1, -52)
forceButton.BackgroundColor3 = Color3.fromRGB(168, 45, 45)
forceButton.BorderSizePixel = 0
forceButton.Font = Enum.Font.GothamBold
forceButton.TextSize = 14
forceButton.TextColor3 = Color3.fromRGB(255, 255, 255)
forceButton.Text = "Force Open Main Menu"
forceButton.Parent = panel

local forceCorner = Instance.new("UICorner")
forceCorner.CornerRadius = UDim.new(0, 10)
forceCorner.Parent = forceButton

local dismissButton = Instance.new("TextButton")
dismissButton.Size = UDim2.new(0.38, -6, 0, 40)
dismissButton.Position = UDim2.new(0.62, 0, 1, -52)
dismissButton.BackgroundColor3 = Color3.fromRGB(89, 33, 33)
dismissButton.BorderSizePixel = 0
dismissButton.Font = Enum.Font.GothamBold
dismissButton.TextSize = 14
dismissButton.TextColor3 = Color3.fromRGB(255, 232, 232)
dismissButton.Text = "Hide"
dismissButton.Parent = panel

local dismissCorner = Instance.new("UICorner")
dismissCorner.CornerRadius = UDim.new(0, 10)
dismissCorner.Parent = dismissButton

forceButton.Activated:Connect(function()
    local ok, err = forceMainMenuVisible()
    if ok then
        emergencyGui.Enabled = false
    else
        body.Text = "Recovery failed: " .. tostring(err)
    end
end)

dismissButton.Activated:Connect(function()
    emergencyGui.Enabled = false
end)

task.delay(4, function()
    local stage = getBootstrapStage()
    local hasBootstrapError = stage == "runner-error" or stage == "module-runtime-error"
    if hasBootstrapError and not isMainMenuVisible() then
        emergencyGui.Enabled = true
    end
end)

RunService.RenderStepped:Connect(function()
    if emergencyGui.Enabled and isMainMenuVisible() then
        emergencyGui.Enabled = false
    end
end)
