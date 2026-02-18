--[[
    DMGUI.client.lua
    Dungeon Master control panel
    Place in: StarterGui/DMGUI/
    
    Only visible to DM players. Provides controls for:
    - Game state management
    - Combat control (start/end, turn management)
    - Player management (HP/Mana modification, status effects)
    - Item spawning
    - Area reveal
    - Dice override
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for modules
local Modules = ReplicatedStorage:WaitForChild("Modules", 10)
local GameConfig = require(Modules:WaitForChild("GameConfig"))

-- Wait for remotes
local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)

-- ============================================================================
-- CHECK IF DM
-- ============================================================================

local getSessionState = RemotesFolder:WaitForChild("GetSessionState", 5)
local sessionState = getSessionState:InvokeServer()

if not sessionState or not sessionState.IsDM then
    print("DMGUI: Not a DM, skipping initialization")
    return
end

print("DMGUI: Initializing DM Control Panel")

-- ============================================================================
-- CREATE UI
-- ============================================================================

local DMGUI = {}
DMGUI.IsOpen = true

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DMGUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Main Frame (right side)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 280, 0, 500)
mainFrame.Position = UDim2.new(1, -290, 0.5, -250)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 20, 35)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = mainFrame

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 35)
titleLabel.BackgroundColor3 = Color3.fromRGB(100, 50, 150)
titleLabel.TextColor3 = Color3.new(1, 1, 1)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 16
titleLabel.Text = "DUNGEON MASTER"
titleLabel.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = titleLabel

-- Content scroll
local contentScroll = Instance.new("ScrollingFrame")
contentScroll.Size = UDim2.new(1, -10, 1, -45)
contentScroll.Position = UDim2.new(0, 5, 0, 40)
contentScroll.BackgroundTransparency = 1
contentScroll.ScrollBarThickness = 4
contentScroll.CanvasSize = UDim2.new(0, 0, 0, 700)
contentScroll.Parent = mainFrame

local contentLayout = Instance.new("UIListLayout")
contentLayout.Padding = UDim.new(0, 8)
contentLayout.Parent = contentScroll

-- ============================================================================
-- HELPER: CREATE SECTION
-- ============================================================================

local function CreateSection(title)
    local section = Instance.new("Frame")
    section.Size = UDim2.new(1, -10, 0, 0)
    section.AutomaticSize = Enum.AutomaticSize.Y
    section.BackgroundColor3 = Color3.fromRGB(35, 30, 45)
    section.BorderSizePixel = 0
    section.Parent = contentScroll
    
    local sectionCorner = Instance.new("UICorner")
    sectionCorner.CornerRadius = UDim.new(0, 8)
    sectionCorner.Parent = section
    
    local sectionLayout = Instance.new("UIListLayout")
    sectionLayout.Padding = UDim.new(0, 4)
    sectionLayout.Parent = section
    
    local sectionPadding = Instance.new("UIPadding")
    sectionPadding.PaddingAll = UDim.new(0, 8)
    sectionPadding.Parent = section
    
    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, 0, 0, 20)
    titleLbl.BackgroundTransparency = 1
    titleLbl.TextColor3 = Color3.fromRGB(200, 150, 255)
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 12
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Text = title
    titleLbl.LayoutOrder = 0
    titleLbl.Parent = section
    
    return section
end

local function CreateButton(parent, text, order, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(60, 50, 80)
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 11
    btn.Text = text
    btn.LayoutOrder = order or 1
    btn.Parent = parent
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn
    
    if callback then
        btn.MouseButton1Click:Connect(callback)
    end
    
    return btn
end

-- ============================================================================
-- GAME STATE SECTION
-- ============================================================================

local stateSection = CreateSection("GAME STATE")

CreateButton(stateSection, "Start Exploration", 1, function()
    local event = RemotesFolder:FindFirstChild("DMSetGameState")
    if event then event:FireServer(GameConfig.GameState.EXPLORATION) end
end)

CreateButton(stateSection, "Pause Session", 2, function()
    local event = RemotesFolder:FindFirstChild("DMSetGameState")
    if event then event:FireServer(GameConfig.GameState.PAUSED) end
end)

CreateButton(stateSection, "Start Cutscene", 3, function()
    local event = RemotesFolder:FindFirstChild("DMSetGameState")
    if event then event:FireServer(GameConfig.GameState.CUTSCENE) end
end)

-- ============================================================================
-- COMBAT SECTION
-- ============================================================================

local combatSection = CreateSection("COMBAT")

CreateButton(combatSection, "Start Combat", 1, function()
    local event = RemotesFolder:FindFirstChild("DMStartCombat")
    if event then event:FireServer() end
end)

CreateButton(combatSection, "End Combat", 2, function()
    local event = RemotesFolder:FindFirstChild("DMEndCombat")
    if event then event:FireServer() end
end)

CreateButton(combatSection, "Next Turn", 3, function()
    -- This would require getting current player and moving to next
    print("DMGUI: Use DMSetTurn to manually set turns")
end)

-- ============================================================================
-- PLAYER SECTION
-- ============================================================================

local playerSection = CreateSection("PLAYERS")

local selectedPlayer = nil

-- Player dropdown (simplified as buttons)
local function RefreshPlayerList()
    -- Remove old player buttons
    for _, child in ipairs(playerSection:GetChildren()) do
        if child.Name:sub(1, 7) == "Player_" then
            child:Destroy()
        end
    end
    
    local order = 10
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then -- Don't show DM
            local btn = CreateButton(playerSection, "Select: " .. p.Name, order, function()
                selectedPlayer = p
                print("DMGUI: Selected player - " .. p.Name)
            end)
            btn.Name = "Player_" .. p.Name
            order = order + 1
        end
    end
end

RefreshPlayerList()
Players.PlayerAdded:Connect(RefreshPlayerList)
Players.PlayerRemoving:Connect(RefreshPlayerList)

CreateButton(playerSection, "Heal Selected (+20 HP)", 100, function()
    if selectedPlayer then
        local event = RemotesFolder:FindFirstChild("DMModifyHP")
        if event then event:FireServer(selectedPlayer.Name, 20) end
    end
end)

CreateButton(playerSection, "Damage Selected (-10 HP)", 101, function()
    if selectedPlayer then
        local event = RemotesFolder:FindFirstChild("DMModifyHP")
        if event then event:FireServer(selectedPlayer.Name, -10) end
    end
end)

CreateButton(playerSection, "Restore Mana (+20)", 102, function()
    if selectedPlayer then
        local event = RemotesFolder:FindFirstChild("DMModifyMana")
        if event then event:FireServer(selectedPlayer.Name, 20) end
    end
end)

CreateButton(playerSection, "Anchor/Unanchor", 103, function()
    if selectedPlayer then
        local event = RemotesFolder:FindFirstChild("DMAnchorPlayer")
        if event then event:FireServer(selectedPlayer.Name, true) end
    end
end)

-- ============================================================================
-- STATUS SECTION
-- ============================================================================

local statusSection = CreateSection("STATUS EFFECTS")

local commonStatuses = {"Burning", "Poisoned", "Stunned", "Inspired", "Shielded", "Cursed"}

for i, statusName in ipairs(commonStatuses) do
    CreateButton(statusSection, "Apply: " .. statusName, i, function()
        if selectedPlayer then
            local event = RemotesFolder:FindFirstChild("DMApplyStatus")
            if event then event:FireServer(selectedPlayer.Name, statusName, 3, 5) end
        else
            print("DMGUI: No player selected!")
        end
    end)
end

-- ============================================================================
-- ITEMS SECTION
-- ============================================================================

local itemsSection = CreateSection("ITEMS")

local commonItems = {"HealthPotion", "ManaPotion", "PhoenixFeather", "IronSword"}

for i, itemName in ipairs(commonItems) do
    CreateButton(itemsSection, "Give: " .. itemName, i, function()
        if selectedPlayer then
            local event = RemotesFolder:FindFirstChild("DMSpawnItem")
            if event then event:FireServer(selectedPlayer.Name, itemName) end
        else
            print("DMGUI: No player selected!")
        end
    end)
end

-- ============================================================================
-- DICE SECTION
-- ============================================================================

local diceSection = CreateSection("DICE")

CreateButton(diceSection, "Roll d20", 1, function()
    local event = RemotesFolder:FindFirstChild("DiceRollRequested")
    if event then event:FireServer(20, "DM Roll") end
end)

-- Override buttons
for i = 1, 20, 5 do
    CreateButton(diceSection, "Override to " .. i, i + 1, function()
        local event = RemotesFolder:FindFirstChild("DMOverrideDice")
        if event then event:FireServer(i) end
    end)
end

-- ============================================================================
-- REGISTER WITH CLIENT STATE
-- ============================================================================

if _G.ClientState then
    _G.ClientState.DMGUI = DMGUI
end

print("DMGUI: DM Control Panel Ready!")

return DMGUI
