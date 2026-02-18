--[[
    DiceUI.client.lua
    Dice roll display overlay
    Place in: StarterGui/DiceUI/
    
    Shows dice roll results prominently on screen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for remotes
local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)

-- ============================================================================
-- CREATE UI
-- ============================================================================

local DiceUI = {}

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DiceUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Dice Result Display (center top)
local resultFrame = Instance.new("Frame")
resultFrame.Name = "ResultFrame"
resultFrame.Size = UDim2.new(0, 200, 0, 120)
resultFrame.Position = UDim2.new(0.5, -100, 0, -130) -- Start off screen
resultFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
resultFrame.BackgroundTransparency = 0.2
resultFrame.BorderSizePixel = 0
resultFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = resultFrame

-- Roller Name
local rollerLabel = Instance.new("TextLabel")
rollerLabel.Name = "RollerLabel"
rollerLabel.Size = UDim2.new(1, 0, 0, 25)
rollerLabel.Position = UDim2.new(0, 0, 0, 5)
rollerLabel.BackgroundTransparency = 1
rollerLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
rollerLabel.Font = Enum.Font.Gotham
rollerLabel.TextSize = 12
rollerLabel.Text = ""
rollerLabel.Parent = resultFrame

-- Big Result Number
local resultLabel = Instance.new("TextLabel")
resultLabel.Name = "ResultLabel"
resultLabel.Size = UDim2.new(1, 0, 0, 60)
resultLabel.Position = UDim2.new(0, 0, 0, 25)
resultLabel.BackgroundTransparency = 1
resultLabel.TextColor3 = Color3.new(1, 1, 1)
resultLabel.Font = Enum.Font.GothamBlack
resultLabel.TextSize = 48
resultLabel.Text = "20"
resultLabel.Parent = resultFrame

-- Reason Label
local reasonLabel = Instance.new("TextLabel")
reasonLabel.Name = "ReasonLabel"
reasonLabel.Size = UDim2.new(1, 0, 0, 20)
reasonLabel.Position = UDim2.new(0, 0, 0, 90)
reasonLabel.BackgroundTransparency = 1
reasonLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
resultLabel.Font = Enum.Font.Gotham
reasonLabel.TextSize = 11
reasonLabel.Text = ""
reasonLabel.Parent = resultFrame

-- ============================================================================
-- ANIMATION
-- ============================================================================

local function AnimateIn()
    resultFrame.Position = UDim2.new(0.5, -100, 0, -130)
    
    local tweenIn = TweenService:Create(
        resultFrame,
        TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Position = UDim2.new(0.5, -100, 0, 80) }
    )
    tweenIn:Play()
end

local function AnimateOut()
    local tweenOut = TweenService:Create(
        resultFrame,
        TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
        { Position = UDim2.new(0.5, -100, 0, -130) }
    )
    tweenOut:Play()
end

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

function DiceUI:ShowRoll(roller, result, reason, isCritical, isFumble)
    rollerLabel.Text = roller .. " rolled:"
    resultLabel.Text = tostring(result)
    reasonLabel.Text = reason or ""
    
    -- Color based on result
    if isCritical or result == 20 then
        resultLabel.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold for nat 20
        resultFrame.BackgroundColor3 = Color3.fromRGB(50, 40, 20)
    elseif isFumble or result == 1 then
        resultLabel.TextColor3 = Color3.fromRGB(255, 50, 50) -- Red for nat 1
        resultFrame.BackgroundColor3 = Color3.fromRGB(50, 20, 20)
    else
        resultLabel.TextColor3 = Color3.new(1, 1, 1)
        resultFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    end
    
    AnimateIn()
    
    -- Auto hide after delay
    delay(3, function()
        AnimateOut()
    end)
end

function DiceUI:ShowRolling(roller, reason)
    rollerLabel.Text = roller .. " is rolling..."
    resultLabel.Text = "?"
    resultLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    reasonLabel.Text = reason or ""
    resultFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    
    AnimateIn()
end

function DiceUI:Hide()
    AnimateOut()
end

-- ============================================================================
-- REMOTE CONNECTIONS
-- ============================================================================

local diceRollStarted = RemotesFolder:WaitForChild("DiceRollStarted", 5)
if diceRollStarted then
    diceRollStarted.OnClientEvent:Connect(function(data)
        DiceUI:ShowRolling(data.Roller, data.Reason)
    end)
end

local diceRollResult = RemotesFolder:WaitForChild("DiceRollResult", 5)
if diceRollResult then
    diceRollResult.OnClientEvent:Connect(function(data)
        local isCritical = data.FinalResult == 20
        local isFumble = data.FinalResult == 1
        DiceUI:ShowRoll(data.Roller, data.FinalResult, data.Reason, isCritical, isFumble)
    end)
end

print("DiceUI: Initialized")

return DiceUI
