local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
while not player do
    task.wait()
    player = Players.LocalPlayer
end

local playerGui = player:WaitForChild("PlayerGui")

local RegionCatalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RegionCatalog"))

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

local function setBootstrapStage(stage)
    setSafeAttribute(playerGui, "BootstrapStage", stage)
    setSafeAttribute(player, "BootstrapStage", stage)
end

local function getOnboardingDismissed()
    local value = getSafeAttribute(playerGui, "OnboardingDismissed")
    if value == nil then
        value = getSafeAttribute(player, "OnboardingDismissed")
    end
    return value == true
end

local function setOnboardingDismissed(value)
    setSafeAttribute(playerGui, "OnboardingDismissed", value)
    setSafeAttribute(player, "OnboardingDismissed", value)
end

setBootstrapStage("stable-start")

if getSafeAttribute(playerGui, "OnboardingDismissed") == nil and getSafeAttribute(player, "OnboardingDismissed") == nil then
    setOnboardingDismissed(false)
end

local existingHud = playerGui:FindFirstChild("YeetExHUD")
if existingHud and existingHud:IsA("ScreenGui") then
    existingHud:Destroy()
end

local existingOnboarding = playerGui:FindFirstChild("YeetExOnboarding")
if existingOnboarding and existingOnboarding:IsA("ScreenGui") then
    existingOnboarding:Destroy()
end

local hudGui = Instance.new("ScreenGui")
hudGui.Name = "YeetExHUD"
hudGui.ResetOnSpawn = false
hudGui.IgnoreGuiInset = true
hudGui.DisplayOrder = 100
hudGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hudGui.Parent = playerGui

local hudCard = Instance.new("Frame")
hudCard.Name = "HUDCard"
hudCard.Position = UDim2.new(0, 16, 0, 16)
hudCard.Size = UDim2.fromOffset(360, 140)
hudCard.BackgroundColor3 = Color3.fromRGB(20, 27, 40)
hudCard.BorderSizePixel = 0
hudCard.Parent = hudGui

local hudCorner = Instance.new("UICorner")
hudCorner.CornerRadius = UDim.new(0, 12)
hudCorner.Parent = hudCard

local hudStroke = Instance.new("UIStroke")
hudStroke.Color = Color3.fromRGB(88, 212, 255)
hudStroke.Transparency = 0.25
hudStroke.Parent = hudCard

local hudTitle = Instance.new("TextLabel")
hudTitle.BackgroundTransparency = 1
hudTitle.Position = UDim2.new(0, 12, 0, 10)
hudTitle.Size = UDim2.new(1, -24, 0, 28)
hudTitle.Font = Enum.Font.GothamBold
hudTitle.TextSize = 20
hudTitle.TextXAlignment = Enum.TextXAlignment.Left
hudTitle.TextColor3 = Color3.fromRGB(255, 214, 121)
hudTitle.Text = "YeetEx Dispatch"
hudTitle.Parent = hudCard

local hudSubtitle = Instance.new("TextLabel")
hudSubtitle.BackgroundTransparency = 1
hudSubtitle.Position = UDim2.new(0, 12, 0, 40)
hudSubtitle.Size = UDim2.new(1, -24, 0, 20)
hudSubtitle.Font = Enum.Font.Gotham
hudSubtitle.TextSize = 13
hudSubtitle.TextXAlignment = Enum.TextXAlignment.Left
hudSubtitle.TextColor3 = Color3.fromRGB(194, 209, 224)
hudSubtitle.Text = "Parcel Pandemonium: Special Delivery"
hudSubtitle.Parent = hudCard

local openMenuButton = Instance.new("TextButton")
openMenuButton.Name = "OpenMainMenuButton"
openMenuButton.Position = UDim2.new(0, 12, 1, -42)
openMenuButton.Size = UDim2.new(1, -24, 0, 30)
openMenuButton.BackgroundColor3 = Color3.fromRGB(45, 110, 193)
openMenuButton.BorderSizePixel = 0
openMenuButton.Font = Enum.Font.GothamBold
openMenuButton.TextSize = 13
openMenuButton.TextColor3 = Color3.fromRGB(255, 255, 255)
openMenuButton.Text = "Open Main Menu"
openMenuButton.Parent = hudCard

local openMenuCorner = Instance.new("UICorner")
openMenuCorner.CornerRadius = UDim.new(0, 8)
openMenuCorner.Parent = openMenuButton

local onboardingGui = Instance.new("ScreenGui")
onboardingGui.Name = "YeetExOnboarding"
onboardingGui.ResetOnSpawn = false
onboardingGui.IgnoreGuiInset = true
onboardingGui.DisplayOrder = 2000
onboardingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
onboardingGui.Enabled = true
onboardingGui.Parent = playerGui

local welcomeOverlay = Instance.new("Frame")
welcomeOverlay.Name = "WelcomeOverlay"
welcomeOverlay.Size = UDim2.fromScale(1, 1)
welcomeOverlay.BackgroundColor3 = Color3.fromRGB(6, 9, 16)
welcomeOverlay.BackgroundTransparency = 0.08
welcomeOverlay.BorderSizePixel = 0
welcomeOverlay.Visible = true
welcomeOverlay.Parent = onboardingGui

local overlayCard = Instance.new("Frame")
overlayCard.Name = "WelcomeCard"
overlayCard.AnchorPoint = Vector2.new(0.5, 0.5)
overlayCard.Position = UDim2.fromScale(0.5, 0.5)
overlayCard.Size = UDim2.fromOffset(860, 650)
overlayCard.BackgroundColor3 = Color3.fromRGB(15, 22, 35)
overlayCard.BorderSizePixel = 0
overlayCard.Parent = welcomeOverlay

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 14)
cardCorner.Parent = overlayCard

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = Color3.fromRGB(88, 212, 255)
cardStroke.Transparency = 0.2
cardStroke.Parent = overlayCard

local pageRoot = Instance.new("Frame")
pageRoot.Name = "PageRoot"
pageRoot.Size = UDim2.fromScale(1, 1)
pageRoot.BackgroundTransparency = 1
pageRoot.Parent = overlayCard

local function makeLabel(parent, text, size, y, h, bold)
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 24, 0, y)
    lbl.Size = UDim2.new(1, -48, 0, h)
    lbl.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    lbl.TextSize = size
    lbl.TextWrapped = true
    lbl.TextColor3 = Color3.fromRGB(214, 225, 239)
    lbl.Text = text
    lbl.Parent = parent
    return lbl
end

local function makeButton(parent, text, xScale, xOff, y, color)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(xScale, xOff, 0, 42)
    btn.Position = UDim2.new(0, 24 + xOff, 1, y)
    btn.BackgroundColor3 = color
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 17
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = text
    btn.Parent = parent

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = btn

    return btn
end

local landingPage = Instance.new("Frame")
landingPage.Name = "LandingPage"
landingPage.Size = UDim2.fromScale(1, 1)
landingPage.BackgroundTransparency = 1
landingPage.Parent = pageRoot

local landingTitle = makeLabel(landingPage, "Parcel Pandemonium", 56, 30, 70, true)
landingTitle.TextColor3 = Color3.fromRGB(255, 214, 121)
landingTitle.Text = "Parcel Pandemonium: Special Delivery"
landingTitle.Size = UDim2.new(1, -48, 0, 92)
landingTitle.TextWrapped = false
landingTitle.TextSize = 46

local landingLogo = Instance.new("ImageLabel")
landingLogo.Name = "MainLogo"
landingLogo.BackgroundTransparency = 1
landingLogo.Position = UDim2.new(0.5, -260, 0, 126)
landingLogo.Size = UDim2.fromOffset(520, 390)
landingLogo.ScaleType = Enum.ScaleType.Fit
landingLogo.Image = "rbxassetid://107092155438402"
landingLogo.Parent = landingPage

makeLabel(landingPage, "Welcome to YeetEx. Packages won't deliver themselves, and the geese are already angry.", 20, 510, 62, false)

local landingNext = makeButton(landingPage, "Take Me To My First Briefing", 1, -48, -64, Color3.fromRGB(0, 164, 109))
landingNext.AnchorPoint = Vector2.new(0.5, 0)
landingNext.Position = UDim2.new(0.5, 0, 1, -64)
landingNext.Size = UDim2.fromOffset(520, 42)

local missionPage = Instance.new("Frame")
missionPage.Name = "MissionPage"
missionPage.Size = UDim2.fromScale(1, 1)
missionPage.BackgroundTransparency = 1
missionPage.Visible = false
missionPage.Parent = pageRoot

local missionLogo = Instance.new("ImageLabel")
missionLogo.Name = "YeetExLogo"
missionLogo.BackgroundTransparency = 1
missionLogo.Position = UDim2.new(0.5, -150, 0, 52)
missionLogo.Size = UDim2.fromOffset(300, 88)
missionLogo.ScaleType = Enum.ScaleType.Fit
missionLogo.Image = "rbxassetid://109869594077827"
missionLogo.Parent = missionPage

local missionCard = Instance.new("Frame")
missionCard.Name = "AssignmentCard"
missionCard.Size = UDim2.new(1, -112, 0, 342)
missionCard.Position = UDim2.new(0, 56, 0, 160)
missionCard.BackgroundColor3 = Color3.fromRGB(16, 36, 56)
missionCard.BackgroundTransparency = 0.2
missionCard.BorderSizePixel = 0
missionCard.Parent = missionPage

local missionCardCorner = Instance.new("UICorner")
missionCardCorner.CornerRadius = UDim.new(0, 12)
missionCardCorner.Parent = missionCard

local missionCardStroke = Instance.new("UIStroke")
missionCardStroke.Color = Color3.fromRGB(58, 141, 205)
missionCardStroke.Thickness = 1
missionCardStroke.Transparency = 0.35
missionCardStroke.Parent = missionCard

local missionMeta = makeLabel(missionCard, "ASSIGNMENT ID: YX-0713      PRIORITY: HIGH      STATUS: TRUCK WARMING UP", 14, 16, 28, true)
missionMeta.TextColor3 = Color3.fromRGB(154, 214, 255)
missionMeta.TextSize = 14

local missionDivider = Instance.new("Frame")
missionDivider.Size = UDim2.new(1, -56, 0, 1)
missionDivider.Position = UDim2.new(0, 28, 0, 50)
missionDivider.BackgroundColor3 = Color3.fromRGB(79, 122, 164)
missionDivider.BackgroundTransparency = 0.35
missionDivider.BorderSizePixel = 0
missionDivider.Parent = missionCard

local missionBody = makeLabel(
    missionCard,
    "ROLE: YeetEx Courier\nSUPERVISOR: Dispatch AI (over-caffeinated)\n\n1. Pick your route in Briefing.\n2. Grab the parcel and hit the road.\n3. Follow the marker and beat the timer.\n4. Cash out, rank up, and unlock tougher gigs.",
    18,
    72,
    210,
    false
)
missionBody.Size = UDim2.new(1, -92, 0, 210)
missionBody.TextXAlignment = Enum.TextXAlignment.Left
missionBody.TextYAlignment = Enum.TextYAlignment.Top

local missionTip = makeLabel(missionCard, "Dispatch Note: the riskier the route, the fatter the paycheck... and the wilder the shift.", 16, 286, 58, false)
missionTip.TextColor3 = Color3.fromRGB(187, 228, 255)

local missionBack = makeButton(missionPage, "Previous", 0.35, 0, -64, Color3.fromRGB(117, 71, 181))
local missionNext = makeButton(missionPage, "Next", 0.6, 300, -64, Color3.fromRGB(0, 164, 109))
missionBack.Size = UDim2.fromOffset(290, 44)
missionBack.AnchorPoint = Vector2.new(1, 0)
missionBack.Position = UDim2.new(0.5, -12, 1, -58)
missionNext.Size = UDim2.fromOffset(290, 44)
missionNext.AnchorPoint = Vector2.new(0, 0)
missionNext.Position = UDim2.new(0.5, 12, 1, -58)

local briefingPage = Instance.new("Frame")
briefingPage.Name = "BriefingPage"
briefingPage.Size = UDim2.fromScale(1, 1)
briefingPage.BackgroundTransparency = 1
briefingPage.Visible = false
briefingPage.Parent = pageRoot

local briefingTitle = makeLabel(briefingPage, "Briefing", 42, 24, 58, true)
briefingTitle.TextColor3 = Color3.fromRGB(255, 214, 121)
briefingTitle.Text = "Logistics Dashboard"

local tabRow = Instance.new("Frame")
tabRow.Size = UDim2.new(1, -48, 0, 40)
tabRow.Position = UDim2.new(0, 24, 0, 88)
tabRow.BackgroundTransparency = 1
tabRow.Parent = briefingPage

local routeTab = Instance.new("TextButton")
routeTab.Size = UDim2.new(0.33, -4, 1, 0)
routeTab.Position = UDim2.new(0, 0, 0, 0)
routeTab.BackgroundColor3 = Color3.fromRGB(0, 164, 109)
routeTab.BorderSizePixel = 0
routeTab.Font = Enum.Font.GothamBold
routeTab.TextSize = 14
routeTab.TextColor3 = Color3.fromRGB(255, 255, 255)
routeTab.Text = "Route"
routeTab.Parent = tabRow

local howToTab = routeTab:Clone()
howToTab.Position = UDim2.new(0.33, 2, 0, 0)
howToTab.BackgroundColor3 = Color3.fromRGB(41, 56, 78)
howToTab.Text = "How To Play"
howToTab.Parent = tabRow

local controlsTab = routeTab:Clone()
controlsTab.Position = UDim2.new(0.66, 4, 0, 0)
controlsTab.BackgroundColor3 = Color3.fromRGB(41, 56, 78)
controlsTab.Text = "Controls"
controlsTab.Parent = tabRow

local function round(b)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = b
end
round(routeTab)
round(howToTab)
round(controlsTab)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -48, 0, 420)
content.Position = UDim2.new(0, 24, 0, 138)
content.BackgroundColor3 = Color3.fromRGB(19, 28, 43)
content.BorderSizePixel = 0
content.Parent = briefingPage
local contentCorner = Instance.new("UICorner")
contentCorner.CornerRadius = UDim.new(0, 12)
contentCorner.Parent = content

local routePage = Instance.new("Frame")
routePage.Size = UDim2.fromScale(1, 1)
routePage.BackgroundTransparency = 1
routePage.Parent = content

local howToPage = Instance.new("Frame")
howToPage.Size = UDim2.fromScale(1, 1)
howToPage.BackgroundTransparency = 1
howToPage.Visible = false
howToPage.Parent = content

local controlsPage = Instance.new("Frame")
controlsPage.Size = UDim2.fromScale(1, 1)
controlsPage.BackgroundTransparency = 1
controlsPage.Visible = false
controlsPage.Parent = content

local focusedIndex = 1
local routeName = makeLabel(routePage, "", 30, 18, 40, true)
routeName.TextColor3 = Color3.fromRGB(240, 244, 249)
local routeMeta = makeLabel(routePage, "", 18, 62, 28, true)
routeMeta.TextColor3 = Color3.fromRGB(187, 228, 255)
local routeText = makeLabel(routePage, "", 17, 312, 36, false)
routeText.Size = UDim2.new(1, -64, 0, 36)
routeText.TextXAlignment = Enum.TextXAlignment.Center

local mapPreview = Instance.new("ImageLabel")
mapPreview.Name = "MapPreview"
mapPreview.BackgroundTransparency = 1
mapPreview.BorderSizePixel = 0
mapPreview.Position = UDim2.new(0.5, -230, 0, 88)
mapPreview.Size = UDim2.fromOffset(460, 226)
mapPreview.ScaleType = Enum.ScaleType.Fit
mapPreview.Parent = routePage

local mapPreviewCorner = Instance.new("UICorner")
mapPreviewCorner.CornerRadius = UDim.new(0, 10)
mapPreviewCorner.Parent = mapPreview

local mapPreviewBasePosition = mapPreview.Position
local mapTransitionVersion = 0

local function transitionMapPreview(nextImage)
    mapTransitionVersion += 1
    local version = mapTransitionVersion

    local offsetPosition = UDim2.new(
        mapPreviewBasePosition.X.Scale,
        mapPreviewBasePosition.X.Offset + 12,
        mapPreviewBasePosition.Y.Scale,
        mapPreviewBasePosition.Y.Offset
    )

    local fadeOut = TweenService:Create(
        mapPreview,
        TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {ImageTransparency = 1}
    )
    fadeOut:Play()

    task.delay(0.09, function()
        if version ~= mapTransitionVersion then
            return
        end

        mapPreview.Image = nextImage
        mapPreview.Position = offsetPosition

        local fadeIn = TweenService:Create(
            mapPreview,
            TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {
                ImageTransparency = 0,
                Position = mapPreviewBasePosition,
            }
        )
        fadeIn:Play()
    end)
end

local mapPreviewByKey = {
    Suburbia = "rbxassetid://97262552236989",
    PineRidgeForest = "rbxassetid://107003494737469",
    RockyMountains = "rbxassetid://70867642182423",
    DustDevilDesert = "rbxassetid://90703646763453",
    MetroMadnessCity = "rbxassetid://92832988149457",
    Antarctica = "rbxassetid://93992057922240",
    ChaosDimension = "rbxassetid://138217647579013",
}

local prevRoute = makeButton(routePage, "Previous", 0.34, 0, -110, Color3.fromRGB(45, 74, 112))
local nextRoute = makeButton(routePage, "Next", 0.34, 255, -110, Color3.fromRGB(45, 74, 112))
local routeSelect = makeButton(routePage, "Set Active Route", 1, -48, -58, Color3.fromRGB(0, 164, 109))
prevRoute.Text = "<"
prevRoute.TextSize = 30
prevRoute.Size = UDim2.fromOffset(46, 46)
prevRoute.AnchorPoint = Vector2.new(1, 0.5)
prevRoute.Position = UDim2.new(0.5, -246, 0, 201)
nextRoute.Text = ">"
nextRoute.TextSize = 30
nextRoute.Size = UDim2.fromOffset(46, 46)
nextRoute.AnchorPoint = Vector2.new(0, 0.5)
nextRoute.Position = UDim2.new(0.5, 246, 0, 201)
routeSelect.Size = UDim2.fromOffset(370, 42)
routeSelect.AnchorPoint = Vector2.new(0.5, 0)
routeSelect.Position = UDim2.new(0.5, 0, 1, -52)

local selectedRegionKey = RegionCatalog[1] and RegionCatalog[1].Key or "Suburbia"

local function refreshRoute()
    local region = RegionCatalog[focusedIndex] or RegionCatalog[1]
    if not region then
        return
    end

    routeName.Text = region.DisplayName
    routeMeta.Text = string.format("Required Rep: %d | Payout x%.1f", region.RequiredReputation or 0, region.RewardMultiplier or 1)
    routeText.Text = "Hazards: " .. table.concat(region.Hazards or {}, ", ")
    transitionMapPreview(mapPreviewByKey[region.Key] or mapPreviewByKey.Suburbia)

    prevRoute.Visible = focusedIndex > 1
    nextRoute.Visible = focusedIndex < #RegionCatalog

    if selectedRegionKey == region.Key then
        routeSelect.Text = "Route Active"
        routeSelect.BackgroundColor3 = Color3.fromRGB(53, 95, 77)
    else
        routeSelect.Text = "Set Active Route"
        routeSelect.BackgroundColor3 = Color3.fromRGB(0, 164, 109)
    end
end

makeLabel(howToPage, "How To Play", 28, 16, 36, true).TextColor3 = Color3.fromRGB(255, 214, 121)
local howToBody = makeLabel(
    howToPage,
    "SETUP\n-----\n1. Open Route and pick a map that matches your current reputation.\n2. Press Start Delivery Shift to begin your run.\n\nDELIVERY LOOP\n-------------\n1. Accept a delivery from the HUD.\n2. Pick up the parcel and follow the marker.\n3. Deliver before the timer reaches zero.\n\nPROGRESSION\n-----------\nREP: Successful runs increase reputation and unlock harder maps.\nPAYOUT: Harder maps pay more per delivery.\n\nPRO TIPS\n--------\n- If a route feels too chaotic, drop to an easier map and farm rep.\n- Keep momentum through hazards; stopping usually costs more time.",
    18,
    60,
    320,
    false
)
howToBody.Size = UDim2.new(1, -72, 0, 320)
howToBody.TextXAlignment = Enum.TextXAlignment.Left
howToBody.TextYAlignment = Enum.TextYAlignment.Top

makeLabel(controlsPage, "Controls", 28, 16, 36, true).TextColor3 = Color3.fromRGB(255, 214, 121)
local controlsBody = makeLabel(
    controlsPage,
    "MOVEMENT\n--------\nW / A / S / D or Left Stick   -> Drive / steer\nSpace                         -> Jump / hop obstacle\n\nMISSION FLOW\n------------\nHUD: Accept Delivery          -> Start active job\nMarker: Follow waypoint       -> Navigate to destination\nTimer: Beat the clock         -> Deliver before time runs out\n\nNAVIGATION\n----------\nMenu: Open Main Menu          -> Return to onboarding screens\nRoute Tab: Choose Map         -> Pick region before starting shift\nSet Active Route              -> Confirm current map\n\nSURVIVAL TIPS\n-------------\n- Hazards vary by map: keep momentum and avoid hard stops.\n- Higher-tier maps pay more, but route chaos increases fast.",
    18,
    60,
    320,
    false
)
controlsBody.Size = UDim2.new(1, -72, 0, 320)
controlsBody.TextXAlignment = Enum.TextXAlignment.Left
controlsBody.TextYAlignment = Enum.TextYAlignment.Top

local briefingBack = makeButton(briefingPage, "Previous", 0.35, 0, -64, Color3.fromRGB(117, 71, 181))
local briefingStart = makeButton(briefingPage, "Start Delivery Shift", 0.6, 300, -64, Color3.fromRGB(0, 164, 109))
briefingBack.Size = UDim2.fromOffset(290, 44)
briefingBack.AnchorPoint = Vector2.new(1, 0)
briefingBack.Position = UDim2.new(0.5, -12, 1, -58)
briefingStart.Size = UDim2.fromOffset(290, 44)
briefingStart.AnchorPoint = Vector2.new(0, 0)
briefingStart.Position = UDim2.new(0.5, 12, 1, -58)

local function setTab(tab)
    routePage.Visible = tab == "route"
    howToPage.Visible = tab == "howto"
    controlsPage.Visible = tab == "controls"

    if tab == "route" then
        briefingTitle.Text = "Logistics Dashboard"
    elseif tab == "howto" then
        briefingTitle.Text = "Standard Operating Chaos"
    else
        briefingTitle.Text = "Compliance Inputs"
    end

    routeTab.BackgroundColor3 = tab == "route" and Color3.fromRGB(0, 164, 109) or Color3.fromRGB(41, 56, 78)
    howToTab.BackgroundColor3 = tab == "howto" and Color3.fromRGB(45, 110, 193) or Color3.fromRGB(41, 56, 78)
    controlsTab.BackgroundColor3 = tab == "controls" and Color3.fromRGB(117, 71, 181) or Color3.fromRGB(41, 56, 78)
end

local function showPage(name)
    landingPage.Visible = name == "landing"
    missionPage.Visible = name == "mission"
    briefingPage.Visible = name == "briefing"

    if name == "briefing" then
        setTab("route")
        refreshRoute()
    end
end

local function showMenu()
    onboardingGui.Enabled = true
    onboardingGui.DisplayOrder = 2000
    welcomeOverlay.Visible = true
    setOnboardingDismissed(false)
end

local function hideMenu()
    welcomeOverlay.Visible = false
    onboardingGui.Enabled = false
    setOnboardingDismissed(true)
end

landingNext.Activated:Connect(function()
    showPage("mission")
end)

missionBack.Activated:Connect(function()
    showPage("landing")
end)

missionNext.Activated:Connect(function()
    showPage("briefing")
end)

routeTab.Activated:Connect(function()
    setTab("route")
end)

howToTab.Activated:Connect(function()
    setTab("howto")
end)

controlsTab.Activated:Connect(function()
    setTab("controls")
end)

prevRoute.Activated:Connect(function()
    focusedIndex -= 1
    if focusedIndex < 1 then
        focusedIndex = #RegionCatalog
    end
    refreshRoute()
end)

nextRoute.Activated:Connect(function()
    focusedIndex += 1
    if focusedIndex > #RegionCatalog then
        focusedIndex = 1
    end
    refreshRoute()
end)

routeSelect.Activated:Connect(function()
    local region = RegionCatalog[focusedIndex]
    if not region then
        return
    end
    selectedRegionKey = region.Key
    refreshRoute()
end)

briefingBack.Activated:Connect(function()
    showPage("mission")
end)

briefingStart.Activated:Connect(function()
    hideMenu()
end)

openMenuButton.Activated:Connect(function()
    showMenu()
    showPage("landing")
end)

player.CharacterAdded:Connect(function()
    if not getOnboardingDismissed() then
        showMenu()
        showPage("landing")
    end
end)

if getOnboardingDismissed() then
    hideMenu()
else
    showMenu()
    showPage("landing")
end

setBootstrapStage("menu-shown")

return true
