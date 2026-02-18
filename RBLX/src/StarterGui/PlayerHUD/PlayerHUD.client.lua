--[[
    PlayerHUD.client.lua
    Player heads-up display showing HP, Mana, Status, Gold, Turn info
    Place in: StarterGui/PlayerHUD/
    
    Creates all UI elements programmatically.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for modules
local Modules = ReplicatedStorage:WaitForChild("Modules", 10)
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local StatusEffects = require(Modules:WaitForChild("StatusEffects"))

-- ============================================================================
-- CREATE HUD
-- ============================================================================

local HUD = {}
HUD.Visible = true
HUD.IsDead = false
HUD.StatusIcons = {}

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PlayerHUD"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Main Frame (bottom left)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 250, 0, 150)
mainFrame.Position = UDim2.new(0, 20, 1, -170)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
mainFrame.BackgroundTransparency = 0.2
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = mainFrame

-- HP Bar
local hpBarBg = Instance.new("Frame")
hpBarBg.Name = "HPBarBg"
hpBarBg.Size = UDim2.new(0.9, 0, 0, 25)
hpBarBg.Position = UDim2.new(0.05, 0, 0, 15)
hpBarBg.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
hpBarBg.BorderSizePixel = 0
hpBarBg.Parent = mainFrame

local hpBarCorner = Instance.new("UICorner")
hpBarCorner.CornerRadius = UDim.new(0, 4)
hpBarCorner.Parent = hpBarBg

local hpBar = Instance.new("Frame")
hpBar.Name = "HPBar"
hpBar.Size = UDim2.new(1, 0, 1, 0)
hpBar.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
hpBar.BorderSizePixel = 0
hpBar.Parent = hpBarBg

local hpBarInnerCorner = Instance.new("UICorner")
hpBarInnerCorner.CornerRadius = UDim.new(0, 4)
hpBarInnerCorner.Parent = hpBar

local hpLabel = Instance.new("TextLabel")
hpLabel.Name = "HPLabel"
hpLabel.Size = UDim2.new(1, 0, 1, 0)
hpLabel.BackgroundTransparency = 1
hpLabel.TextColor3 = Color3.new(1, 1, 1)
hpLabel.TextStrokeTransparency = 0.5
hpLabel.Font = Enum.Font.GothamBold
hpLabel.TextSize = 14
hpLabel.Text = "HP: 100/100"
hpLabel.Parent = hpBarBg

-- Mana Bar
local manaBarBg = Instance.new("Frame")
manaBarBg.Name = "ManaBarBg"
manaBarBg.Size = UDim2.new(0.9, 0, 0, 20)
manaBarBg.Position = UDim2.new(0.05, 0, 0, 45)
manaBarBg.BackgroundColor3 = Color3.fromRGB(20, 20, 60)
manaBarBg.BorderSizePixel = 0
manaBarBg.Parent = mainFrame

local manaBarCorner = Instance.new("UICorner")
manaBarCorner.CornerRadius = UDim.new(0, 4)
manaBarCorner.Parent = manaBarBg

local manaBar = Instance.new("Frame")
manaBar.Name = "ManaBar"
manaBar.Size = UDim2.new(1, 0, 1, 0)
manaBar.BackgroundColor3 = Color3.fromRGB(50, 100, 200)
manaBar.BorderSizePixel = 0
manaBar.Parent = manaBarBg

local manaBarInnerCorner = Instance.new("UICorner")
manaBarInnerCorner.CornerRadius = UDim.new(0, 4)
manaBarInnerCorner.Parent = manaBar

local manaLabel = Instance.new("TextLabel")
manaLabel.Name = "ManaLabel"
manaLabel.Size = UDim2.new(1, 0, 1, 0)
manaLabel.BackgroundTransparency = 1
manaLabel.TextColor3 = Color3.new(1, 1, 1)
manaLabel.TextStrokeTransparency = 0.5
manaLabel.Font = Enum.Font.GothamBold
manaLabel.TextSize = 12
manaLabel.Text = "Mana: 50/50"
manaLabel.Parent = manaBarBg

-- Gold Display
local goldLabel = Instance.new("TextLabel")
goldLabel.Name = "GoldLabel"
goldLabel.Size = UDim2.new(0.5, 0, 0, 20)
goldLabel.Position = UDim2.new(0.05, 0, 0, 70)
goldLabel.BackgroundTransparency = 1
goldLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
goldLabel.TextXAlignment = Enum.TextXAlignment.Left
goldLabel.Font = Enum.Font.GothamBold
goldLabel.TextSize = 14
goldLabel.Text = "Gold: 0"
goldLabel.Parent = mainFrame

-- Status Icons Container
local statusFrame = Instance.new("Frame")
statusFrame.Name = "StatusFrame"
statusFrame.Size = UDim2.new(0.9, 0, 0, 36)
statusFrame.Position = UDim2.new(0.05, 0, 0, 95)
statusFrame.BackgroundTransparency = 1
statusFrame.Parent = mainFrame

local statusLayout = Instance.new("UIListLayout")
statusLayout.FillDirection = Enum.FillDirection.Horizontal
statusLayout.Padding = UDim.new(0, 4)
statusLayout.Parent = statusFrame

-- Turn Indicator (top center)
local turnFrame = Instance.new("Frame")
turnFrame.Name = "TurnFrame"
turnFrame.Size = UDim2.new(0, 300, 0, 50)
turnFrame.Position = UDim2.new(0.5, -150, 0, 10)
turnFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
turnFrame.BackgroundTransparency = 0.3
turnFrame.BorderSizePixel = 0
turnFrame.Visible = false
turnFrame.Parent = screenGui

local turnCorner = Instance.new("UICorner")
turnCorner.CornerRadius = UDim.new(0, 8)
turnCorner.Parent = turnFrame

local turnLabel = Instance.new("TextLabel")
turnLabel.Name = "TurnLabel"
turnLabel.Size = UDim2.new(1, 0, 1, 0)
turnLabel.BackgroundTransparency = 1
turnLabel.TextColor3 = Color3.new(1, 1, 1)
turnLabel.Font = Enum.Font.GothamBold
turnLabel.TextSize = 18
turnLabel.Text = "Current Turn: ---"
turnLabel.Parent = turnFrame

-- Session State (top right)
local stateLabel = Instance.new("TextLabel")
stateLabel.Name = "StateLabel"
stateLabel.Size = UDim2.new(0, 200, 0, 30)
stateLabel.Position = UDim2.new(1, -210, 0, 10)
stateLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
stateLabel.BackgroundTransparency = 0.3
stateLabel.TextColor3 = Color3.new(1, 1, 1)
stateLabel.Font = Enum.Font.Gotham
stateLabel.TextSize = 12
stateLabel.Text = "Waiting for DM..."
stateLabel.Parent = screenGui

local stateCorner = Instance.new("UICorner")
stateCorner.CornerRadius = UDim.new(0, 4)
stateCorner.Parent = stateLabel

-- Dead Overlay
local deadOverlay = Instance.new("Frame")
deadOverlay.Name = "DeadOverlay"
deadOverlay.Size = UDim2.new(1, 0, 1, 0)
deadOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
deadOverlay.BackgroundTransparency = 0.7
deadOverlay.Visible = false
deadOverlay.ZIndex = 100
deadOverlay.Parent = screenGui

local deadLabel = Instance.new("TextLabel")
deadLabel.Name = "DeadLabel"
deadLabel.Size = UDim2.new(1, 0, 0, 100)
deadLabel.Position = UDim2.new(0, 0, 0.4, 0)
deadLabel.BackgroundTransparency = 1
deadLabel.TextColor3 = Color3.fromRGB(200, 50, 50)
deadLabel.Font = Enum.Font.GothamBlack
deadLabel.TextSize = 48
deadLabel.Text = "YOU ARE DEAD"
deadLabel.ZIndex = 101
deadLabel.Parent = deadOverlay

-- ============================================================================
-- HUD FUNCTIONS
-- ============================================================================

function HUD:UpdateHP(current, max)
    local ratio = max > 0 and (current / max) or 0
    
    TweenService:Create(hpBar, TweenInfo.new(0.3), {
        Size = UDim2.new(ratio, 0, 1, 0)
    }):Play()
    
    hpLabel.Text = "HP: " .. math.floor(current) .. "/" .. math.floor(max)
    
    -- Color change based on HP
    if ratio < 0.25 then
        hpBar.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
    elseif ratio < 0.5 then
        hpBar.BackgroundColor3 = Color3.fromRGB(200, 100, 0)
    else
        hpBar.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    end
end

function HUD:UpdateMana(current, max)
    local ratio = max > 0 and (current / max) or 0
    
    TweenService:Create(manaBar, TweenInfo.new(0.3), {
        Size = UDim2.new(ratio, 0, 1, 0)
    }):Play()
    
    manaLabel.Text = "Mana: " .. math.floor(current) .. "/" .. math.floor(max)
end

function HUD:UpdateGold(gold)
    goldLabel.Text = "Gold: " .. tostring(gold)
end

function HUD:UpdateTurn(playerName, isMyTurn)
    turnFrame.Visible = true
    turnLabel.Text = "Current Turn: " .. playerName
    
    if isMyTurn then
        turnFrame.BackgroundColor3 = Color3.fromRGB(50, 100, 50)
        turnLabel.Text = "YOUR TURN!"
    else
        turnFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    end
end

function HUD:HideTurnIndicator()
    turnFrame.Visible = false
end

function HUD:UpdateState(state)
    local stateTexts = {
        WAITING_FOR_DM = "Waiting for DM...",
        SESSION_ACTIVE = "Session Active",
        EXPLORATION = "Exploring",
        COMBAT = "In Combat!",
        CUTSCENE = "Cutscene",
        PAUSED = "Paused",
    }
    
    stateLabel.Text = stateTexts[state] or state
    
    if state ~= "COMBAT" then
        HUD:HideTurnIndicator()
    end
end

function HUD:AddStatus(data)
    -- Remove existing if present
    HUD:RemoveStatus(data.Status)
    
    -- Create status icon
    local icon = Instance.new("Frame")
    icon.Name = "Status_" .. data.Status
    icon.Size = UDim2.new(0, 32, 0, 32)
    icon.BackgroundColor3 = data.Color or Color3.new(1, 1, 1)
    icon.BorderSizePixel = 0
    icon.Parent = statusFrame
    
    local iconCorner = Instance.new("UICorner")
    iconCorner.CornerRadius = UDim.new(0, 4)
    iconCorner.Parent = icon
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 10
    label.Text = data.Status:sub(1, 3):upper()
    label.Parent = icon
    
    HUD.StatusIcons[data.Status] = icon
end

function HUD:RemoveStatus(statusName)
    local icon = HUD.StatusIcons[statusName]
    if icon then
        icon:Destroy()
        HUD.StatusIcons[statusName] = nil
    end
end

function HUD:SetDead(isDead)
    HUD.IsDead = isDead
    deadOverlay.Visible = isDead
    
    if isDead then
        mainFrame.BackgroundTransparency = 0.7
    else
        mainFrame.BackgroundTransparency = 0.2
    end
end

function HUD:SetVisible(visible)
    HUD.Visible = visible
    screenGui.Enabled = visible
end

-- ============================================================================
-- REGISTER WITH CLIENT STATE
-- ============================================================================

if _G.ClientState then
    _G.ClientState.HUD = HUD
end

print("PlayerHUD: Initialized")

return HUD
