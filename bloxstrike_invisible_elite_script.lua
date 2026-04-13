-- ====================================================================
-- BloxStrike Professional Script - Invisible & Elite Version
-- Optimized for Xeno Executor v1.3.30
-- ====================================================================

-- Core Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- Configuration Table (No UI, so values are hardcoded but can be changed here)
local Config = {
    Aimbot = {
        Enabled = true, -- Aimbot is always enabled, activated by keybind
        Smoothness = 0.15, -- Default smoothness
        FOV = 150, -- Default FOV in pixels
        TargetPart = "Head", -- Default target part
        ActivationKey = Enum.KeyCode.MouseButton2 -- Right Mouse Button
    },
    SilentAim = {
        Enabled = true, -- Silent Aim is always enabled
        FOV = 100,
        HitChance = 100
    },
    ESP = {
        Enabled = true, -- ESP is enabled by default, toggle with F4
        Box = true,
        Skeleton = true,
        Glow = true,
        Name = true,
        Health = true,
        TeamCheck = true,
        EnemyColor = Color3.fromRGB(255, 0, 0), -- Red for enemies
        TeamColor = Color3.fromRGB(0, 255, 0) -- Green for teammates
    },
    AntiAim = {
        Enabled = false, -- Anti-Aim is disabled by default, toggle with F8
        Pitch = "Jitter", -- Options: None, Down, Up, Jitter
        Yaw = "Spin" -- Options: None, Backward, Spin, Jitter
    }
}

-- ====================================================================
-- Helper Functions
-- ====================================================================

-- Get Closest Player within FOV
local function GetClosestPlayer(fov)
    local closest = nil
    local shortestDistance = fov

    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            if Config.ESP.TeamCheck and player.Team == LocalPlayer.Team then continue end
            
            local pos, onScreen = Camera:WorldToViewportPoint(player.Character.HumanoidRootPart.Position)
            if onScreen then
                local distance = (Vector2.new(pos.X, pos.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude
                if distance < shortestDistance then
                    closest = player
                    shortestDistance = distance
                end
            end
        end
    end
    return closest
end

-- ====================================================================
-- Aimbot Logic
-- ====================================================================

RunService.RenderStepped:Connect(function()
    if not Config.Aimbot.Enabled then return end
    
    local isPressed = false
    if Config.Aimbot.ActivationKey.Name:find("MouseButton") then
        isPressed = UserInputService:IsMouseButtonPressed(Config.Aimbot.ActivationKey)
    else
        isPressed = UserInputService:IsKeyDown(Config.Aimbot.ActivationKey)
    end

    if isPressed then
        local target = GetClosestPlayer(Config.Aimbot.FOV)
        if target and target.Character and target.Character:FindFirstChild(Config.Aimbot.TargetPart) then
            local targetPart = target.Character[Config.Aimbot.TargetPart]
            local targetPos = targetPart.Position
            local camPos = Camera.CFrame.Position
            local targetCFrame = CFrame.new(camPos, targetPos)
            Camera.CFrame = Camera.CFrame:Lerp(targetCFrame, Config.Aimbot.Smoothness)
        end
    end
end)

-- ====================================================================
-- Silent Aim Logic (Hooking Metatable)
-- ====================================================================

local mt = getrawmetatable(game)
local oldNamecall = mt.__namecall
setreadonly(mt, false)

mt.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local args = {...}

    if Config.SilentAim.Enabled and method == "FireServer" and (self.Name == "ShootEvent" or self.Name == "Fire") then -- Common shoot event names
        local target = GetClosestPlayer(Config.SilentAim.FOV)
        if target and target.Character and target.Character:FindFirstChild("Head") then
            -- Redirect bullet to head with a hit chance
            if math.random(1, 100) <= Config.SilentAim.HitChance then
                args[1] = target.Character.Head.Position
            end
            return oldNamecall(self, unpack(args))
        end
    end

    return oldNamecall(self, ...)
end)

setreadonly(mt, true)

-- ====================================================================
-- ESP Logic (Drawing for Box/Skeleton/Name/Health and Highlight for Glow)
-- ====================================================================

local bones = {
    {"Head", "Neck"},
    {"Neck", "UpperTorso"},
    {"UpperTorso", "RightShoulder"},
    {"RightShoulder", "RightUpperArm"},
    {"RightUpperArm", "RightLowerArm"},
    {"RightLowerArm", "RightHand"},
    {"UpperTorso", "LeftShoulder"},
    {"LeftShoulder", "LeftUpperArm"},
    {"LeftUpperArm", "LeftLowerArm"},
    {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "LowerTorso"},
    {"LowerTorso", "RightHip"},
    {"RightHip", "RightUpperLeg"},
    {"RightUpperLeg", "RightLowerLeg"},
    {"RightLowerLeg", "RightFoot"},
    {"LowerTorso", "LeftHip"},
    {"LeftHip", "LeftUpperLeg"},
    {"LeftUpperLeg", "LeftLowerLeg"},
    {"LeftLowerLeg", "LeftFoot"},
}

local playerESPTable = {}

local function CreateESP(player)
    if playerESPTable[player.UserId] then return end
    local espData = {
        Box = Drawing.new("Square"),
        Skeleton = {},
        NameText = Drawing.new("Text"),
        HealthText = Drawing.new("Text"),
        Highlight = Instance.new("Highlight")
    }

    -- Box ESP
    espData.Box.Visible = false
    espData.Box.Color = Config.ESP.EnemyColor
    espData.Box.Thickness = 1
    espData.Box.Transparency = 1
    espData.Box.Filled = false

    -- Skeleton ESP
    for i = 1, #bones do
        espData.Skeleton[i] = Drawing.new("Line")
        espData.Skeleton[i].Visible = false
        espData.Skeleton[i].Color = Config.ESP.EnemyColor
        espData.Skeleton[i].Thickness = 1
        espData.Skeleton[i].Transparency = 1
    end

    -- Name ESP
    espData.NameText.Visible = false
    espData.NameText.Color = Config.ESP.EnemyColor
    espData.NameText.Size = 14
    espData.NameText.Outline = true
    espData.NameText.Text = player.Name

    -- Health ESP
    espData.HealthText.Visible = false
    espData.HealthText.Color = Config.ESP.EnemyColor
    espData.HealthText.Size = 12
    espData.HealthText.Outline = true

    -- Glow ESP (Highlight)
    espData.Highlight.Name = "ManusESP"
    espData.Highlight.Parent = player.Character or player.CharacterAdded:Wait()
    espData.Highlight.FillColor = Config.ESP.EnemyColor
    espData.Highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    espData.Highlight.FillTransparency = 0.5
    espData.Highlight.OutlineTransparency = 0
    espData.Highlight.Enabled = false -- Controlled by Config.ESP.Enabled and TeamCheck

    playerESPTable[player.UserId] = espData

    local function updateESP()
        if not Config.ESP.Enabled then
            espData.Box.Visible = false
            for _, line in pairs(espData.Skeleton) do line.Visible = false end
            espData.NameText.Visible = false
            espData.HealthText.Visible = false
            espData.Highlight.Enabled = false
            return
        end

        if player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player ~= LocalPlayer then
            local rootPart = player.Character.HumanoidRootPart
            local head = player.Character:FindFirstChild("Head")
            local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
            if not head or not humanoid then return end

            local pos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
            local headPos, headOnScreen = Camera:WorldToViewportPoint(head.Position)
            
            local isTeamMate = Config.ESP.TeamCheck and player.Team == LocalPlayer.Team
            local espColor = isTeamMate and Config.ESP.TeamColor or Config.ESP.EnemyColor

            -- Update colors based on team
            espData.Box.Color = espColor
            for _, line in pairs(espData.Skeleton) do line.Color = espColor end
            espData.NameText.Color = espColor
            espData.Highlight.FillColor = espColor

            -- Glow ESP
            espData.Highlight.Enabled = Config.ESP.Glow and not isTeamMate

            if onScreen and not isTeamMate then
                local footPos, footOnScreen = Camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, rootPart.Size.Y/2, 0))

                -- Box ESP
                if Config.ESP.Box and headOnScreen and footOnScreen then
                    local height = math.abs(headPos.Y - footPos.Y)
                    local width = height * 0.6 -- Approximate width
                    espData.Box.Size = Vector2.new(width, height)
                    espData.Box.Position = Vector2.new(pos.X - width / 2, headPos.Y)
                    espData.Box.Visible = true
                else
                    espData.Box.Visible = false
                end

                -- Skeleton ESP
                if Config.ESP.Skeleton then
                    local boneIndex = 1
                    for _, bonePair in pairs(bones) do
                        local part1 = player.Character:FindFirstChild(bonePair[1], true)
                        local part2 = player.Character:FindFirstChild(bonePair[2], true)

                        if part1 and part2 then
                            local p1, s1 = Camera:WorldToViewportPoint(part1.Position)
                            local p2, s2 = Camera:WorldToViewportPoint(part2.Position)

                            if s1 and s2 then
                                espData.Skeleton[boneIndex].From = Vector2.new(p1.X, p1.Y)
                                espData.Skeleton[boneIndex].To = Vector2.new(p2.X, p2.Y)
                                espData.Skeleton[boneIndex].Visible = true
                            else
                                espData.Skeleton[boneIndex].Visible = false
                            end
                        else
                            espData.Skeleton[boneIndex].Visible = false
                        end
                        boneIndex = boneIndex + 1
                    end
                else
                    for _, line in pairs(espData.Skeleton) do line.Visible = false end
                end

                -- Name ESP
                if Config.ESP.Name and headOnScreen then
                    espData.NameText.Position = Vector2.new(headPos.X, headPos.Y - 20)
                    espData.NameText.Visible = true
                else
                    espData.NameText.Visible = false
                end

                -- Health ESP
                if Config.ESP.Health and footOnScreen then
                    espData.HealthText.Text = tostring(math.floor(humanoid.Health)) .. " HP"
                    espData.HealthText.Position = Vector2.new(footPos.X, footPos.Y + 5)
                    espData.HealthText.Visible = true
                    if humanoid.Health < 30 then
                        espData.HealthText.Color = Color3.fromRGB(255, 0, 0)
                    elseif humanoid.Health < 60 then
                        espData.HealthText.Color = Color3.fromRGB(255, 255, 0)
                    else
                        espData.HealthText.Color = Color3.fromRGB(0, 255, 0)
                    end
                else
                    espData.HealthText.Visible = false
                end

            else
                espData.Box.Visible = false
                for _, line in pairs(espData.Skeleton) do line.Visible = false end
                espData.NameText.Visible = false
                espData.HealthText.Visible = false
            end
        else
            espData.Box.Visible = false
            for _, line in pairs(espData.Skeleton) do line.Visible = false end
            espData.NameText.Visible = false
            espData.HealthText.Visible = false
            espData.Highlight.Enabled = false
        end
    end

    player.CharacterAdded:Connect(function(char)
        espData.Highlight.Parent = char
        updateESP()
    end)
    player.CharacterRemoving:Connect(function()
        espData.Highlight.Parent = nil
    end)
    RunService.RenderStepped:Connect(updateESP)
end

Players.PlayerRemoving:Connect(function(player)
    local espData = playerESPTable[player.UserId]
    if espData then
        espData.Box:Remove()
        for _, line in pairs(espData.Skeleton) do
            line:Remove()
        end
        espData.NameText:Remove()
        espData.HealthText:Remove()
        espData.Highlight:Destroy()
        playerESPTable[player.UserId] = nil
    end
end)

-- ====================================================================
-- Anti-Aim Logic (Experimental)
-- ====================================================================

RunService.RenderStepped:Connect(function()
    if not Config.AntiAim.Enabled or not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return end

    local rootPart = LocalPlayer.Character.HumanoidRootPart
    local currentCFrame = rootPart.CFrame

    -- Pitch Anti-Aim
    if Config.AntiAim.Pitch == "Down" then
        rootPart.CFrame = CFrame.new(currentCFrame.p) * CFrame.Angles(math.rad(80), currentCFrame:ToOrientation(), 0)
    elseif Config.AntiAim.Pitch == "Up" then
        rootPart.CFrame = CFrame.new(currentCFrame.p) * CFrame.Angles(math.rad(-80), currentCFrame:ToOrientation(), 0)
    elseif Config.AntiAim.Pitch == "Jitter" then
        rootPart.CFrame = CFrame.new(currentCFrame.p) * CFrame.Angles(math.rad(math.random(-80, 80)), currentCFrame:ToOrientation(), 0)
    end

    -- Yaw Anti-Aim
    if Config.AntiAim.Yaw == "Backward" then
        rootPart.CFrame = CFrame.new(currentCFrame.p) * CFrame.Angles(currentCFrame:ToOrientation(), math.rad(180), 0)
    elseif Config.AntiAim.Yaw == "Spin" then
        rootPart.CFrame = CFrame.new(currentCFrame.p) * CFrame.Angles(currentCFrame:ToOrientation(), tick() * 10, 0)
    elseif Config.AntiAim.Yaw == "Jitter" then
        rootPart.CFrame = CFrame.new(currentCFrame.p) * CFrame.Angles(currentCFrame:ToOrientation(), math.rad(math.random(0, 360)), 0)
    end
end)

-- ====================================================================
-- Keybinds for Toggling Features
-- ====================================================================

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end

    if input.KeyCode == Enum.KeyCode.F4 then
        Config.ESP.Enabled = not Config.ESP.Enabled
        print("ESP Toggled: " .. tostring(Config.ESP.Enabled))
    elseif input.KeyCode == Enum.KeyCode.F8 then
        Config.AntiAim.Enabled = not Config.AntiAim.Enabled
        print("Anti-Aim Toggled: " .. tostring(Config.AntiAim.Enabled))
    end
end)

-- ====================================================================
-- Initial Setup
-- ====================================================================

for _, player in pairs(Players:GetPlayers()) do
    CreateESP(player)
end
Players.PlayerAdded:Connect(CreateESP)

print("BloxStrike Professional Script Loaded! ESP (F4), Anti-Aim (F8), Aimbot (RMB).")
