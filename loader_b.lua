-- ============================================
-- スクリプトB：マネキン搭乗＆透明化（完全版）
-- スクリプトAと併用
-- ============================================

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    MannequinOffset = CFrame.new(0, 4.3, 0),
    SearchRadius    = 30,
    MannequinHeightMin = 3.0,
    MannequinHeightMax = 8.0,
}

local active = false
local mannequin = nil
local originalTransparency = {}
local conn = nil

-- キャラクター透明化
local function setCharacterTransparency(character, transparency)
    for _, desc in ipairs(character:GetDescendants()) do
        if desc:IsA("BasePart") then
            if transparency == nil then
                if originalTransparency[desc] then
                    desc.Transparency = originalTransparency[desc]
                end
            else
                if not originalTransparency[desc] then
                    originalTransparency[desc] = desc.Transparency
                end
                desc.Transparency = transparency
            end
        end
    end
end

-- マネキン候補を探す（プレイヤー以外の人間サイズのModel）
local function findMannequin(originPos, radius)
    local best, bestDist = nil, radius
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and not obj:IsDescendantOf(LocalPlayer.Character) then
            local isPlayer = false
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character and obj == plr.Character then
                    isPlayer = true
                    break
                end
            end
            if not isPlayer then
                local cf, size = obj:GetBoundingBox()
                local dist = (cf.Position - originPos).Magnitude
                if dist <= radius and size.Y >= CONFIG.MannequinHeightMin and size.Y <= CONFIG.MannequinHeightMax then
                    if size.X < 10 and size.Z < 10 then
                        if dist < bestDist then
                            best = obj
                            bestDist = dist
                        end
                    end
                end
            end
        end
    end
    return best
end

-- UI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MannequinRideUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local rideBtn = Instance.new("TextButton")
rideBtn.Size = UDim2.new(0, 200, 0, 40)
rideBtn.Position = UDim2.new(0, 10, 0, 200)
rideBtn.BackgroundColor3 = Color3.fromRGB(60, 160, 60)
rideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
rideBtn.Text = "マネキンを乗せる"
rideBtn.TextScaled = true
rideBtn.Font = Enum.Font.GothamBold
rideBtn.Parent = screenGui

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0, 200, 0, 24)
statusLabel.Position = UDim2.new(0, 10, 0, 244)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
statusLabel.TextScaled = true
statusLabel.Font = Enum.Font.Gotham
statusLabel.Text = ""
statusLabel.Parent = screenGui

local function stopRide()
    if not active then return end
    active = false
    if conn then conn:Disconnect() conn = nil end

    -- 降ろしたときにマネキンの固定を解除する
    if mannequin and mannequin.Parent then
        for _, desc in ipairs(mannequin:GetDescendants()) do
            if desc:IsA("BasePart") then
                desc.Anchored = false
                desc.CanCollide = true
                desc.Massless = false
            end
        end
    end

    if LocalPlayer.Character then
        setCharacterTransparency(LocalPlayer.Character, nil)
    end
    originalTransparency = {}
    mannequin = nil
    rideBtn.Text = "マネキンを乗せる"
    statusLabel.Text = ""
end

rideBtn.MouseButton1Click:Connect(function()
    if active then
        stopRide()
        return
    end

    if not shared.SpiderActive then
        statusLabel.Text = "先に蜘蛛を出してください"
        return
    end

    local character = LocalPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local target = findMannequin(hrp.Position, CONFIG.SearchRadius)
    if not target then
        statusLabel.Text = "近くにマネキンが見つかりません"
        return
    end

    mannequin = target
    active = true
    rideBtn.Text = "降ろす"
    statusLabel.Text = "搭乗中: " .. mannequin.Name

    -- マネキンの物理を固定
    for _, desc in ipairs(mannequin:GetDescendants()) do
        if desc:IsA("BasePart") then
            desc.Anchored = true
            desc.CanCollide = false
            desc.Massless = true
        end
    end

    -- 本体透明化
    setCharacterTransparency(character, 1)

    conn = RunService.Heartbeat:Connect(function()
        if not active then return end
        if not shared.SpiderActive or not shared.SpiderCF then return end
        if not mannequin or not mannequin.Parent then
            stopRide()
            return
        end
        mannequin:PivotTo(shared.SpiderCF * CONFIG.MannequinOffset)
    end)
end)

LocalPlayer.CharacterAdded:Connect(function()
    if active then stopRide() end
end)
