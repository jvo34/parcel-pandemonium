local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HazardService = {}
HazardService._activeChasers = 0
HazardService._activeParcelDrops = {}

local MAX_ACTIVE_CHASERS = 20
local CHASER_LIFETIME = 12
local SQUIRREL_RECOVER_WINDOW = 10

local CHASER_STATS = {
    Dog = {
        Color = Color3.fromRGB(143, 101, 64),
        Speed = 38,
        SpeedVariance = 6,
        SlowAmount = 4,
        SlowDuration = 2,
    },
    Squirrel = {
        Color = Color3.fromRGB(116, 73, 42),
        Speed = 44,
        SlowAmount = 5,
        SlowDuration = 2.5,
        TimerPenaltySeconds = 10,
    },
    Penguin = {
        Color = Color3.fromRGB(56, 61, 69),
        Speed = 34,
        ChargeSpeed = 84,
        SlowAmount = 6,
        SlowDuration = 3,
        TelegraphSeconds = 0.8,
        ChargeSeconds = 0.9,
    },
    Goose = {
        Color = Color3.fromRGB(240, 245, 255),
        Speed = 42,
        SlowAmount = 5,
        SlowDuration = 2,
    },
}

local function getHumanoid(player)
    if not player.Character then
        return nil
    end
    return player.Character:FindFirstChildOfClass("Humanoid")
end

function HazardService:Init(context)
    self._context = context
    self._hazardFolder = Workspace:FindFirstChild("Hazards")
    if not self._hazardFolder then
        self._hazardFolder = Instance.new("Folder")
        self._hazardFolder.Name = "Hazards"
        self._hazardFolder.Parent = Workspace
    end

    self._activeParcelDrops = {}
end

local function getRoot(player)
    if not player.Character then
        return nil
    end
    return player.Character:FindFirstChild("HumanoidRootPart")
end

function HazardService:_spawnChaser(chaserType, targetPlayer)
    if self._activeChasers >= MAX_ACTIVE_CHASERS then
        return
    end

    local stats = CHASER_STATS[chaserType]
    if not stats then
        return
    end

    local root = getRoot(targetPlayer)
    if not root then
        return
    end

    self._activeChasers += 1

    local model = Instance.new("Model")
    model.Name = chaserType .. "Hazard"
    model.Parent = self._hazardFolder

    local body = Instance.new("Part")
    body.Name = "Body"
    body.Size = Vector3.new(2.2, 1.4, 3)
    body.Material = Enum.Material.SmoothPlastic
    body.Color = stats.Color
    body.TopSurface = Enum.SurfaceType.Smooth
    body.BottomSurface = Enum.SurfaceType.Smooth
    body.CanCollide = false
    body.Anchored = true
    body.Position = root.Position + Vector3.new(math.random(-16, 16), 2, math.random(-16, 16))
    body.Parent = model

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(1.4, 1.2, 1.4)
    head.Material = Enum.Material.SmoothPlastic
    head.Color = Color3.fromRGB(245, 245, 245)
    head.CanCollide = false
    head.Anchored = true
    head.Position = body.Position + Vector3.new(0, 0.9, -1.1)
    head.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = body
    weld.Part1 = head
    weld.Parent = body

    model.PrimaryPart = body

    local hitDebounce = {}
    local dodgeAwarded = {}
    local chargeState = {
        TelegraphEnd = 0,
        ChargeEnd = 0,
        NextChargeAt = os.clock() + (math.random(12, 30) / 10),
        Cycle = 0,
    }
    local speedOffset = math.random(-math.floor(stats.SpeedVariance or 0), math.floor(stats.SpeedVariance or 0))
    local flankSign = (math.random() < 0.5) and -1 or 1
    local flankDistance = math.random(8, 14)

    local alive = true
    local heartbeatConnection
    heartbeatConnection = RunService.Heartbeat:Connect(function(dt)
        if not alive or not model.Parent then
            return
        end

        local targetRoot = getRoot(targetPlayer)
        if not targetRoot or not body.Parent then
            return
        end

        local delta = targetRoot.Position - body.Position
        local distance = delta.Magnitude
        if distance < 2 then
            return
        end

        local now = os.clock()
        local speed = math.max(6, stats.Speed + speedOffset)

        if chaserType == "Penguin" then
            if now >= chargeState.NextChargeAt and now >= chargeState.ChargeEnd and now >= chargeState.TelegraphEnd then
                chargeState.TelegraphEnd = now + stats.TelegraphSeconds
                chargeState.ChargeEnd = chargeState.TelegraphEnd + stats.ChargeSeconds
                chargeState.NextChargeAt = chargeState.ChargeEnd + (math.random(16, 30) / 10)
                chargeState.Cycle += 1
                dodgeAwarded = {}
            end

            if now < chargeState.TelegraphEnd then
                speed = 8
                body.Color = Color3.fromRGB(255, 214, 94)
                head.Color = Color3.fromRGB(255, 227, 138)
            elseif now < chargeState.ChargeEnd then
                speed = stats.ChargeSpeed
                body.Color = Color3.fromRGB(120, 209, 255)
                head.Color = Color3.fromRGB(184, 236, 255)
            else
                body.Color = stats.Color
                head.Color = Color3.fromRGB(245, 245, 245)
            end
        end

        local targetPosition = targetRoot.Position
        if chaserType == "Dog" then
            local deliveryService = self._context.Services.DeliveryService
            local activeDelivery = deliveryService and deliveryService:GetActiveDelivery(targetPlayer)
            if activeDelivery and activeDelivery.destination then
                local routeVector = activeDelivery.destination.Position - targetRoot.Position
                if routeVector.Magnitude > 1 then
                    local routeDir = routeVector.Unit
                    local lateral = routeDir:Cross(Vector3.new(0, 1, 0))
                    if lateral.Magnitude < 0.1 then
                        lateral = targetRoot.CFrame.RightVector
                    end
                    targetPosition = targetRoot.Position + (lateral.Unit * flankDistance * flankSign) + (routeDir * 5)
                end
            end
        end

        local steering = targetPosition - body.Position
        if steering.Magnitude < 1 then
            return
        end

        local direction = steering.Unit
        local step = math.min(steering.Magnitude, speed * dt)
        local newPosition = body.Position + (direction * step)
        local newCFrame = CFrame.new(newPosition, newPosition + direction)
        body.CFrame = newCFrame
        head.CFrame = newCFrame * CFrame.new(0, 0.9, -1.1)

        for _, player in ipairs(Players:GetPlayers()) do
            local victimRoot = getRoot(player)
            local victimHumanoid = getHumanoid(player)
            if victimRoot and victimHumanoid then
                local hitDistance = (victimRoot.Position - newPosition).Magnitude

                if chaserType == "Penguin"
                    and now >= chargeState.TelegraphEnd
                    and now < chargeState.ChargeEnd
                    and hitDistance > 4
                    and hitDistance <= 8
                    and not dodgeAwarded[player.UserId]
                then
                    dodgeAwarded[player.UserId] = true
                    self._context.Services.PlayerDataService:AdjustMoney(player, 8)
                    self._context.Services.PlayerDataService:AdjustReputation(player, 2)
                    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
                    if notify then
                        notify:FireClient(player, "Clean dodge! +$8 and +2 reputation.")
                    end
                end

                if hitDistance <= 4 and not hitDebounce[player.UserId] then
                    hitDebounce[player.UserId] = true
                    victimRoot.AssemblyLinearVelocity = (victimRoot.Position - newPosition).Unit * 45 + Vector3.new(0, 20, 0)
                    victimHumanoid.WalkSpeed = math.max(8, victimHumanoid.WalkSpeed - stats.SlowAmount)

                    if chaserType == "Squirrel" then
                        self._context.Services.DeliveryService:ApplyTimePenalty(
                            player,
                            stats.TimerPenaltySeconds,
                            string.format("Squirrel theft! Dispatch timer reduced by %ds.", stats.TimerPenaltySeconds)
                        )
                        self:_startSquirrelParcelDrop(player)
                    end

                    task.delay(stats.SlowDuration, function()
                        if victimHumanoid.Parent then
                            self._context.Services.EquipmentService:ApplyMovementStats(player)
                        end
                        hitDebounce[player.UserId] = nil
                    end)
                end
            end
        end
    end)

    task.delay(CHASER_LIFETIME, function()
        alive = false
        if heartbeatConnection then
            heartbeatConnection:Disconnect()
        end
        if model.Parent then
            model:Destroy()
        end
        self._activeChasers = math.max(0, self._activeChasers - 1)
    end)
end

function HazardService:_clearParcelDrop(userId)
    local drop = self._activeParcelDrops[userId]
    if not drop then
        return
    end

    self._activeParcelDrops[userId] = nil
    if drop.promptConnection then
        drop.promptConnection:Disconnect()
    end
    if drop.part and drop.part.Parent then
        drop.part:Destroy()
    end
end

function HazardService:_startSquirrelParcelDrop(player)
    local deliveryService = self._context.Services.DeliveryService
    local activeDelivery = deliveryService:GetActiveDelivery(player)
    if not activeDelivery then
        return
    end

    if self._activeParcelDrops[player.UserId] then
        return
    end

    if not deliveryService:PlayerHasParcel(player) then
        return
    end

    local root = getRoot(player)
    if not root then
        return
    end

    deliveryService:RemovePlayerParcels(player)

    local parcel = Instance.new("Part")
    parcel.Name = "DroppedParcel_" .. tostring(player.UserId)
    parcel.Size = Vector3.new(1.5, 1.5, 1.5)
    parcel.Anchored = true
    parcel.CanCollide = false
    parcel.Material = Enum.Material.Cardboard
    parcel.Color = Color3.fromRGB(171, 126, 88)
    parcel.Position = root.Position + Vector3.new(math.random(-5, 5), 2, math.random(-5, 5))
    parcel.Parent = self._hazardFolder

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Recover Parcel"
    prompt.ObjectText = "Dropped Package"
    prompt.RequiresLineOfSight = false
    prompt.HoldDuration = 0.25
    prompt.MaxActivationDistance = 10
    prompt.Parent = parcel

    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notify then
        notify:FireClient(player, "Squirrel stole your parcel. Recover it within 10 seconds!")
    end

    local drop = {
        part = parcel,
        expiresAt = os.clock() + SQUIRREL_RECOVER_WINDOW,
    }
    self._activeParcelDrops[player.UserId] = drop

    drop.promptConnection = prompt.Triggered:Connect(function(triggerPlayer)
        if triggerPlayer ~= player then
            return
        end

        if os.clock() > drop.expiresAt then
            return
        end

        local recovered = deliveryService:RestoreParcelForActiveDelivery(player)
        if recovered and notify then
            notify:FireClient(player, "Parcel recovered. Continue delivery!")
        end
        self:_clearParcelDrop(player.UserId)
    end)

    task.delay(SQUIRREL_RECOVER_WINDOW, function()
        if not self._activeParcelDrops[player.UserId] then
            return
        end

        self:_clearParcelDrop(player.UserId)
        local stillActive = deliveryService:GetActiveDelivery(player)
        if stillActive then
            deliveryService:ForceFailDelivery(player, "Squirrels escaped with the parcel.")
        end
    end)
end

function HazardService:_spawnDogPack(player)
    local packCount = math.random(2, 3)
    for _ = 1, packCount do
        self:_spawnChaser("Dog", player)
    end
end

function HazardService:Start()
    -- Seed porch guys onto all house porches
    task.delay(3, function()
        self:SeedPorchGuys()
    end)

    task.spawn(function()
        while true do
            task.wait(20)
            for _, player in ipairs(Players:GetPlayers()) do
                self:PulseRegionHazard(player)
            end
        end
    end)
end

function HazardService:PulseRegionHazard(player)
    local region = self._context.Services.RegionService:GetHighestUnlockedRegion(player)
    if not region then
        return
    end

    local notification = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)

    if region.Key == "PineRidgeForest" then
        if math.random() < 0.55 then
            self:_spawnChaser("Squirrel", player)
        else
            local humanoid = getHumanoid(player)
            if humanoid then
                local original = humanoid.WalkSpeed
                humanoid.WalkSpeed = math.max(10, original - 4)
                task.delay(4, function()
                    if humanoid.Parent then
                        self._context.Services.EquipmentService:ApplyMovementStats(player)
                    end
                end)
            end
        end
        if notification then
            notification:FireClient(player, "Forest chaos: squirrel raider or mud patch!")
        end
    elseif region.Key == "RockyMountains" then
        local boulder = Instance.new("Part")
        boulder.Shape = Enum.PartType.Ball
        boulder.Size = Vector3.new(8, 8, 8)
        boulder.Color = Color3.fromRGB(89, 89, 89)
        boulder.Material = Enum.Material.Slate
        boulder.Anchored = false
        boulder.Position = Vector3.new(math.random(750, 950), 40, math.random(-40, 40))
        boulder.Parent = self._hazardFolder
        Debris:AddItem(boulder, 8)
        if notification then
            notification:FireClient(player, "Rockslide warning: falling boulder!")
        end
    elseif region.Key == "Suburbia" then
        self:_pulseSuburbia(player)
        if notification then
            notification:FireClient(player, "Suburbia chaos incoming. Could be anything.")
        end
    elseif region.Key == "DustDevilDesert" then
        if notification then
            notification:FireClient(player, "Tumbleweeds rolling across the road.")
        end
    elseif region.Key == "MetroMadnessCity" then
        if notification then
            notification:FireClient(player, "Construction detour. Route compromised.")
        end
    elseif region.Key == "Antarctica" then
        self:_spawnChaser("Penguin", player)
        if notification then
            notification:FireClient(player, "Penguin is telegraphing a slide-charge. Watch for yellow cue.")
        end
    else
        self:_spawnChaser((math.random() < 0.5) and "Dog" or "Goose", player)
        if notification then
            notification:FireClient(player, "Chaos Dimension hazard surge detected.")
        end
    end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- SUBURBIA NPC HAZARDS
-- ─────────────────────────────────────────────────────────────────────────────

-- TikToker: wanders slowly, blocks path. Touching them = timer penalty + viral clip joke.
function HazardService:_spawnTikToker(targetPlayer)
    local root = getRoot(targetPlayer)
    if not root then return end

    local body = Instance.new("Part")
    body.Name = "TikTokerBody"
    body.Size = Vector3.new(2, 5, 1.5)
    body.Material = Enum.Material.SmoothPlastic
    body.Color = Color3.fromRGB(255, 120, 180)
    body.CanCollide = true
    body.Anchored = true
    body.Position = root.Position + Vector3.new(math.random(-20, 20), 3, math.random(-20, 20))
    body.Parent = self._hazardFolder

    local phone = Instance.new("Part")
    phone.Name = "Phone"
    phone.Size = Vector3.new(0.8, 1.4, 0.15)
    phone.Material = Enum.Material.Neon
    phone.Color = Color3.fromRGB(60, 180, 255)
    phone.CanCollide = false
    phone.Anchored = true
    phone.Position = body.Position + Vector3.new(0.8, 1.2, -0.8)
    phone.Parent = self._hazardFolder
    local pw = Instance.new("WeldConstraint")
    pw.Part0 = body; pw.Part1 = phone; pw.Parent = body

    -- Wander direction
    local wanderAngle = math.random() * math.pi * 2
    local wanderSpeed = 5
    local hitDebounce = {}
    local alive = true

    task.delay(18, function()
        alive = false
        if body.Parent then body:Destroy() end
    end)

    local conn
    conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
        if not alive or not body.Parent then
            conn:Disconnect()
            return
        end

        -- Drift wander pattern (slow, phone-absorbed)
        wanderAngle = wanderAngle + (math.random() - 0.5) * 0.08
        local dx = math.cos(wanderAngle) * wanderSpeed * dt
        local dz = math.sin(wanderAngle) * wanderSpeed * dt
        body.CFrame = body.CFrame + Vector3.new(dx, 0, dz)
        phone.CFrame = body.CFrame * CFrame.new(0.8, 1.2, -0.8)

        -- Hit detection
        for _, player in ipairs(Players:GetPlayers()) do
            local vRoot = getRoot(player)
            local vHuman = getHumanoid(player)
            if vRoot and vHuman then
                local dist = (vRoot.Position - body.Position).Magnitude
                if dist < 4 and not hitDebounce[player.UserId] then
                    hitDebounce[player.UserId] = true
                    -- Knockback
                    vRoot.AssemblyLinearVelocity = (vRoot.Position - body.Position).Unit * 28 + Vector3.new(0, 14, 0)
                    -- Timer penalty
                    self._context.Services.DeliveryService:ApplyTimePenalty(player, 8,
                        "You knocked over a TikToker. They filmed it. Already 40k views. -8s.")
                    -- Slow briefly
                    vHuman.WalkSpeed = math.max(8, vHuman.WalkSpeed - 5)
                    task.delay(3, function()
                        if vHuman.Parent then
                            self._context.Services.EquipmentService:ApplyMovementStats(player)
                        end
                        hitDebounce[player.UserId] = nil
                    end)
                end
            end
        end
    end)
end

-- Karen: homes in on nearby players, slows and penalizes with complaints. Classic.
function HazardService:_spawnKaren(targetPlayer)
    local root = getRoot(targetPlayer)
    if not root then return end

    local body = Instance.new("Part")
    body.Name = "KarenBody"
    body.Size = Vector3.new(2, 5, 1.5)
    body.Material = Enum.Material.SmoothPlastic
    body.Color = Color3.fromRGB(255, 210, 170)
    body.CanCollide = false
    body.Anchored = true
    body.Position = root.Position + Vector3.new(math.random(-30, 30), 3, math.random(-30, 30))
    body.Parent = self._hazardFolder

    -- Speech bubble
    local bubble = Instance.new("BillboardGui")
    bubble.Size = UDim2.fromOffset(200, 50)
    bubble.StudsOffset = Vector3.new(0, 4, 0)
    bubble.AlwaysOnTop = false
    bubble.Parent = body
    local bLabel = Instance.new("TextLabel")
    bLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    bLabel.BackgroundTransparency = 0.15
    bLabel.Size = UDim2.fromScale(1, 1)
    bLabel.Font = Enum.Font.GothamBold
    bLabel.TextSize = 12
    bLabel.TextColor3 = Color3.fromRGB(200, 0, 0)
    bLabel.Text = "I need to speak to\nyour manager!"
    bLabel.Parent = bubble
    local uic = Instance.new("UICorner")
    uic.CornerRadius = UDim.new(0, 8)
    uic.Parent = bLabel

    local karenLines = {
        "EXCUSE ME. I ORDERED THIS YESTERDAY.",
        "I'm calling corporate AND the HOA.",
        "My lawn! YOU DROVE ON MY LAWN!",
        "I WILL be leaving a one-star review.",
        "I know the mayor. PERSONALLY.",
        "This is NOT what YeetEx promised.",
    }

    local hitDebounce = {}
    local alive = true
    task.delay(20, function()
        alive = false
        if body.Parent then body:Destroy() end
    end)

    local conn
    conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
        if not alive or not body.Parent then
            conn:Disconnect()
            return
        end

        local tRoot = getRoot(targetPlayer)
        if not tRoot then return end
        local delta    = tRoot.Position - body.Position
        local distance = delta.Magnitude

        if distance > 60 then return end  -- only active when nearby

        -- Walk toward player
        local speed = 12
        if distance > 2 then
            local dir  = delta.Unit
            local step = math.min(distance - 1, speed * dt)
            body.CFrame = CFrame.new(body.Position + dir * step, body.Position + dir)
        end

        -- Cycle speech bubble
        bLabel.Text = karenLines[math.floor(os.clock() * 0.7) % #karenLines + 1]

        -- Complain on contact
        local vHuman = getHumanoid(targetPlayer)
        if distance < 5 and not hitDebounce[targetPlayer.UserId] and vHuman then
            hitDebounce[targetPlayer.UserId] = true
            vHuman.WalkSpeed = math.max(6, vHuman.WalkSpeed - 6)
            self._context.Services.DeliveryService:ApplyTimePenalty(targetPlayer, 12,
                karenLines[math.random(1, #karenLines) ] .. " (-12s)")
            task.delay(4, function()
                if vHuman.Parent then
                    self._context.Services.EquipmentService:ApplyMovementStats(targetPlayer)
                end
                hitDebounce[targetPlayer.UserId] = nil
            end)
        end
    end)
end

-- PorchGuy: sits on a porch. Player gets too close → warning shot → knockback + big penalty.
function HazardService:_spawnPorchGuy(position)
    local body = Instance.new("Part")
    body.Name = "PorchGuyBody"
    body.Size = Vector3.new(2.2, 5, 1.8)
    body.Material = Enum.Material.SmoothPlastic
    body.Color = Color3.fromRGB(200, 160, 120)
    body.CanCollide = false
    body.Anchored = true
    body.Position = position + Vector3.new(0, 3, 0)
    body.Parent = self._hazardFolder

    -- Shotgun prop
    local gun = Instance.new("Part")
    gun.Name = "Shotgun"
    gun.Size = Vector3.new(0.4, 0.4, 4)
    gun.Material = Enum.Material.Metal
    gun.Color = Color3.fromRGB(90, 65, 40)
    gun.CanCollide = false
    gun.Anchored = true
    gun.Position = body.Position + Vector3.new(1.2, -0.5, -1)
    gun.Parent = self._hazardFolder
    local gw = Instance.new("WeldConstraint")
    gw.Part0 = body; gw.Part1 = gun; gw.Parent = body

    local hitDebounce = {}
    local shotCooldown = 0
    local alive = true
    task.delay(30, function()
        alive = false
        if body.Parent then body:Destroy() end
    end)

    local conn
    conn = game:GetService("RunService").Heartbeat:Connect(function(_, _)
        if not alive or not body.Parent then
            conn:Disconnect()
            return
        end

        for _, player in ipairs(Players:GetPlayers()) do
            local vRoot = getRoot(player)
            local vHuman = getHumanoid(player)
            if vRoot and vHuman then
                local dist = (vRoot.Position - body.Position).Magnitude
                local now  = os.clock()

                if dist < 20 and now > shotCooldown and not hitDebounce[player.UserId] then
                    -- Warning shout
                    local notify = self._context.Services.RemoteService:GetRemote(
                        self._context.Config.Remotes.Notification)
                    if notify then
                        notify:FireClient(player, "🔫 Hey! GET OFF MY PROPERTY!")
                    end
                    -- Visual flash (gun glow)
                    gun.Material = Enum.Material.Neon
                    gun.Color = Color3.fromRGB(255, 200, 60)
                    task.delay(0.5, function()
                        if gun.Parent then
                            gun.Material = Enum.Material.Metal
                            gun.Color = Color3.fromRGB(90, 65, 40)
                        end
                    end)

                    if dist < 10 then
                        hitDebounce[player.UserId] = true
                        shotCooldown = now + 8

                        -- Huge knockback
                        vRoot.AssemblyLinearVelocity = (vRoot.Position - body.Position).Unit * 60
                            + Vector3.new(0, 30, 0)
                        vHuman.WalkSpeed = math.max(8, vHuman.WalkSpeed - 4)

                        self._context.Services.DeliveryService:ApplyTimePenalty(player, 15,
                            "🔫 BUCKSHOT! Porch guy is NOT having it. -15s.")

                        task.delay(3, function()
                            if vHuman.Parent then
                                self._context.Services.EquipmentService:ApplyMovementStats(player)
                            end
                            hitDebounce[player.UserId] = nil
                        end)
                    end
                end
            end
        end
    end)
end

-- Sprinkler: stationary, fires in a sweeping arc. Slows players who walk through.
function HazardService:_spawnSprinkler(position)
    local sprinkler = Instance.new("Part")
    sprinkler.Name = "Sprinkler"
    sprinkler.Size = Vector3.new(0.8, 0.8, 0.8)
    sprinkler.Material = Enum.Material.Metal
    sprinkler.Color = Color3.fromRGB(130, 130, 140)
    sprinkler.Anchored = true
    sprinkler.CanCollide = false
    sprinkler.Position = position + Vector3.new(0, 0.5, 0)
    sprinkler.Parent = self._hazardFolder

    local waterParts = {}
    local on = false

    -- Water arc (visual)
    for i = 1, 8 do
        local angle = (i / 8) * math.pi * 2
        local wp = Instance.new("Part")
        wp.Name = "Water" .. i
        wp.Size = Vector3.new(0.6, 0.6, 6)
        wp.Material = Enum.Material.Neon
        wp.Color = Color3.fromRGB(120, 200, 255)
        wp.Transparency = 0.5
        wp.CanCollide = false
        wp.Anchored = true
        wp.Position = position + Vector3.new(math.cos(angle) * 4, 0.8, math.sin(angle) * 4)
        wp.Parent = self._hazardFolder
        wp.Enabled = false
        table.insert(waterParts, { part = wp, angle = angle })
    end

    local hitDebounce = {}
    local lifetime = 25
    task.delay(lifetime, function()
        if sprinkler.Parent then sprinkler:Destroy() end
        for _, w in ipairs(waterParts) do
            if w.part.Parent then w.part:Destroy() end
        end
    end)

    task.spawn(function()
        local elapsed = 0
        local rotAngle = 0
        while elapsed < lifetime do
            on = not on
            rotAngle = rotAngle + 0.1
            for _, w in ipairs(waterParts) do
                if on then
                    w.part.Transparency = 0.5
                    w.part.Position = position + Vector3.new(
                        math.cos(w.angle + rotAngle) * 5, 0.8,
                        math.sin(w.angle + rotAngle) * 5)
                else
                    w.part.Transparency = 1.0
                end
            end

            if on then
                for _, player in ipairs(Players:GetPlayers()) do
                    local vRoot  = getRoot(player)
                    local vHuman = getHumanoid(player)
                    if vRoot and vHuman then
                        local dist = (vRoot.Position - position).Magnitude
                        if dist < 7 and not hitDebounce[player.UserId] then
                            hitDebounce[player.UserId] = true
                            vHuman.WalkSpeed = math.max(8, vHuman.WalkSpeed - 5)
                            local notify = self._context.Services.RemoteService:GetRemote(
                                self._context.Config.Remotes.Notification)
                            if notify then
                                notify:FireClient(player, "💦 Sprinkler got you. Soaked.")
                            end
                            task.delay(3, function()
                                if vHuman.Parent then
                                    self._context.Services.EquipmentService:ApplyMovementStats(player)
                                end
                                hitDebounce[player.UserId] = nil
                            end)
                        end
                    end
                end
            end

            elapsed = elapsed + 0.5
            task.wait(0.5)
        end
    end)
end

-- Distracted Driver: slowly cruises a random route, ramming players causes big penalty.
function HazardService:_spawnDistractedDriver()
    local startX = math.random(-20, 460)
    local startZ = ({ 0, -115, 115 })[math.random(1, 3)]

    local car = Instance.new("Part")
    car.Name = "DistractedDriverCar"
    car.Size = Vector3.new(8, 3, 14)
    car.Material = Enum.Material.SmoothPlastic
    car.Color = Color3.fromRGB(math.random(100, 240), math.random(100, 240), math.random(100, 240))
    car.CanCollide = true
    car.Anchored = true
    car.Position = Vector3.new(startX, 2, startZ)
    car.Parent = self._hazardFolder

    -- Phone on dash (he's texting)
    local billSign = Instance.new("BillboardGui")
    billSign.Size = UDim2.fromOffset(160, 36)
    billSign.StudsOffset = Vector3.new(0, 3, 0)
    billSign.AlwaysOnTop = false
    billSign.Parent = car
    local txt = Instance.new("TextLabel")
    txt.BackgroundTransparency = 1
    txt.Size = UDim2.fromScale(1, 1)
    txt.Font = Enum.Font.GothamBold
    txt.TextSize = 12
    txt.TextColor3 = Color3.fromRGB(255, 220, 60)
    txt.Text = "📱 TYPING..."
    txt.Parent = billSign

    local speed      = math.random(14, 22)
    local direction  = Vector3.new(1, 0, 0) -- start driving east
    local wobble     = 0
    local hitDebounce = {}
    local alive = true
    task.delay(30, function()
        alive = false
        if car.Parent then car:Destroy() end
    end)

    local conn
    conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
        if not alive or not car.Parent then
            conn:Disconnect()
            return
        end

        wobble = wobble + dt * 1.2
        local lateralWobble = math.sin(wobble) * 0.4
        local moveDir = (direction + Vector3.new(lateralWobble, 0, lateralWobble * 0.5)).Unit
        car.CFrame = CFrame.new(car.Position + moveDir * speed * dt, car.Position + moveDir)

        -- Bounce off map edges
        if car.Position.X > 520 or car.Position.X < -70 then
            direction = Vector3.new(-direction.X, 0, direction.Z)
        end

        for _, player in ipairs(Players:GetPlayers()) do
            local vRoot  = getRoot(player)
            local vHuman = getHumanoid(player)
            if vRoot and vHuman then
                local dist = (vRoot.Position - car.Position).Magnitude
                if dist < 6 and not hitDebounce[player.UserId] then
                    hitDebounce[player.UserId] = true
                    vRoot.AssemblyLinearVelocity = moveDir * 50 + Vector3.new(0, 25, 0)
                    self._context.Services.DeliveryService:ApplyTimePenalty(player, 10,
                        "📱 Distracted driver hit you. He was on TikTok. -10s.")
                    task.delay(4, function()
                        hitDebounce[player.UserId] = nil
                    end)
                end
            end
        end
    end)
end

-- ── Suburbia hazard pulse (expanded) ────────────────────────────────────────
function HazardService:_pulseSuburbia(player)
    local roll = math.random(1, 5)
    if roll == 1 then
        self:_spawnDogPack(player)
    elseif roll == 2 then
        self:_spawnTikToker(player)
    elseif roll == 3 then
        self:_spawnKaren(player)
    elseif roll == 4 then
        self:_spawnSprinkler(getRoot(player) and getRoot(player).Position
            + Vector3.new(math.random(-25, 25), 0, math.random(-25, 25))
            or Vector3.new(0, 0, 0))
    else
        self:_spawnDistractedDriver()
    end
end

-- Seed PorchGuys onto house porches at startup
function HazardService:SeedPorchGuys()
    local porches = self._context.Services.WorldService:GetPorchParts()
    for _, porch in ipairs(porches) do
        task.delay(math.random(2, 8), function()
            self:_spawnPorchGuy(porch.Position)
        end)
    end
end

function HazardService:HandleChaosEvent(event)
    local notification = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notification then
        notification:FireAllClients(string.format("Chaos Event: %s - %s", event.DisplayName, event.Description))
    end

    if event.Id == "UFOAbduction" then
        for _, player in ipairs(Players:GetPlayers()) do
            local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.AssemblyLinearVelocity = Vector3.new(0, 85, 0)
            end
        end
    elseif event.Id == "RunawayCarts" then
        for i = 1, 5 do
            local cart = Instance.new("Part")
            cart.Size = Vector3.new(4, 3, 2)
            cart.Material = Enum.Material.Metal
            cart.Color = Color3.fromRGB(165, 165, 165)
            cart.Anchored = false
            cart.Position = Vector3.new(math.random(-40, 60), 6, math.random(-40, 60))
            cart.Parent = self._hazardFolder
            cart.AssemblyLinearVelocity = Vector3.new(math.random(-40, 40), 0, math.random(-40, 40))
            Debris:AddItem(cart, 10)
        end
    elseif event.Id == "GooseInvasion" then
        for _, player in ipairs(Players:GetPlayers()) do
            self:_spawnChaser("Goose", player)
        end
    end
end

return HazardService
