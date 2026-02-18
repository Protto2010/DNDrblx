--[[
    SpellInput.client.lua
    Binary spell input interface
    Place in: StarterGui/SpellInput/
    
    Players enter binary codes (0s and 1s) to cast spells.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for modules
local Modules = ReplicatedStorage:WaitForChild("Modules", 10)
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local SpellBook = require(Modules:WaitForChild("SpellBook"))

-- Wait for remotes
local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)

-- ============================================================================
-- CREATE UI
-- ============================================================================

local SpellInputUI = {}
SpellInputUI.IsOpen = false
SpellInputUI.CurrentCode = ""

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SpellInput"
screenGui.ResetOnSpawn = false
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Main Frame (center)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 350, 0, 250)
mainFrame.Position = UDim2.new(0.5, -175, 0.5, -125)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = mainFrame

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.new(1, 0, 0, 40)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(150, 200, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 20
titleLabel.Text = "SPELL CASTING"
titleLabel.Parent = mainFrame

-- Binary Input Display
local inputFrame = Instance.new("Frame")
inputFrame.Name = "InputFrame"
inputFrame.Size = UDim2.new(0.9, 0, 0, 50)
inputFrame.Position = UDim2.new(0.05, 0, 0, 50)
inputFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
inputFrame.BorderSizePixel = 0
inputFrame.Parent = mainFrame

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 8)
inputCorner.Parent = inputFrame

local inputLabel = Instance.new("TextLabel")
inputLabel.Name = "InputLabel"
inputLabel.Size = UDim2.new(1, 0, 1, 0)
inputLabel.BackgroundTransparency = 1
inputLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
inputLabel.Font = Enum.Font.Code
inputLabel.TextSize = 28
inputLabel.Text = "_ _ _ _ _ _"
inputLabel.Parent = inputFrame

-- Spell Preview
local previewLabel = Instance.new("TextLabel")
previewLabel.Name = "PreviewLabel"
previewLabel.Size = UDim2.new(0.9, 0, 0, 30)
previewLabel.Position = UDim2.new(0.05, 0, 0, 105)
previewLabel.BackgroundTransparency = 1
previewLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
previewLabel.Font = Enum.Font.Gotham
previewLabel.TextSize = 14
previewLabel.Text = "Enter binary code..."
previewLabel.Parent = mainFrame

-- Button Container
local buttonFrame = Instance.new("Frame")
buttonFrame.Name = "ButtonFrame"
buttonFrame.Size = UDim2.new(0.9, 0, 0, 50)
buttonFrame.Position = UDim2.new(0.05, 0, 0, 140)
buttonFrame.BackgroundTransparency = 1
buttonFrame.Parent = mainFrame

local buttonLayout = Instance.new("UIListLayout")
buttonLayout.FillDirection = Enum.FillDirection.Horizontal
buttonLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
buttonLayout.Padding = UDim.new(0, 15)
buttonLayout.Parent = buttonFrame

-- 0 Button
local button0 = Instance.new("TextButton")
button0.Name = "Button0"
button0.Size = UDim2.new(0, 60, 0, 50)
button0.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
button0.TextColor3 = Color3.new(1, 1, 1)
button0.Font = Enum.Font.GothamBlack
button0.TextSize = 28
button0.Text = "0"
button0.Parent = buttonFrame

local button0Corner = Instance.new("UICorner")
button0Corner.CornerRadius = UDim.new(0, 8)
button0Corner.Parent = button0

-- 1 Button
local button1 = Instance.new("TextButton")
button1.Name = "Button1"
button1.Size = UDim2.new(0, 60, 0, 50)
button1.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
button1.TextColor3 = Color3.new(1, 1, 1)
button1.Font = Enum.Font.GothamBlack
button1.TextSize = 28
button1.Text = "1"
button1.Parent = buttonFrame

local button1Corner = Instance.new("UICorner")
button1Corner.CornerRadius = UDim.new(0, 8)
button1Corner.Parent = button1

-- Clear Button
local clearButton = Instance.new("TextButton")
clearButton.Name = "ClearButton"
clearButton.Size = UDim2.new(0, 60, 0, 50)
clearButton.BackgroundColor3 = Color3.fromRGB(100, 50, 50)
clearButton.TextColor3 = Color3.new(1, 1, 1)
clearButton.Font = Enum.Font.GothamBold
clearButton.TextSize = 14
clearButton.Text = "CLEAR"
clearButton.Parent = buttonFrame

local clearCorner = Instance.new("UICorner")
clearCorner.CornerRadius = UDim.new(0, 8)
clearCorner.Parent = clearButton

-- Cast Button
local castButton = Instance.new("TextButton")
castButton.Name = "CastButton"
castButton.Size = UDim2.new(0.5, 0, 0, 40)
castButton.Position = UDim2.new(0.25, 0, 0, 195)
castButton.BackgroundColor3 = Color3.fromRGB(50, 150, 100)
castButton.TextColor3 = Color3.new(1, 1, 1)
castButton.Font = Enum.Font.GothamBlack
castButton.TextSize = 18
castButton.Text = "CAST SPELL"
castButton.Parent = mainFrame

local castCorner = Instance.new("UICorner")
castCorner.CornerRadius = UDim.new(0, 8)
castCorner.Parent = castButton

-- Close Button
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 30, 0, 30)
closeButton.Position = UDim2.new(1, -35, 0, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 18
closeButton.Text = "X"
closeButton.Parent = mainFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 15)
closeCorner.Parent = closeButton

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

local function UpdateDisplay()
    local display = SpellInputUI.CurrentCode
    
    -- Add spacing for readability
    local formatted = ""
    for i = 1, #display do
        formatted = formatted .. display:sub(i, i)
        if i < #display then
            formatted = formatted .. " "
        end
    end
    
    -- Pad with underscores
    local maxLen = GameConfig.UI.BINARY_INPUT_MAX_LENGTH
    local remaining = maxLen - #display
    for i = 1, remaining do
        if formatted ~= "" then
            formatted = formatted .. " "
        end
        formatted = formatted .. "_"
    end
    
    inputLabel.Text = formatted
    
    -- Update preview
    if #display > 0 then
        local spell = SpellBook.GetSpell(display)
        if spell then
            previewLabel.Text = spell.Name .. " (Mana: " .. spell.ManaCost .. ")"
            previewLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
            castButton.BackgroundColor3 = Color3.fromRGB(50, 150, 100)
        else
            previewLabel.Text = "Unknown spell..."
            previewLabel.TextColor3 = Color3.fromRGB(255, 150, 100)
            castButton.BackgroundColor3 = Color3.fromRGB(150, 100, 50)
        end
    else
        previewLabel.Text = "Enter binary code..."
        previewLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    end
end

local function AddDigit(digit)
    if #SpellInputUI.CurrentCode < GameConfig.UI.BINARY_INPUT_MAX_LENGTH then
        SpellInputUI.CurrentCode = SpellInputUI.CurrentCode .. digit
        UpdateDisplay()
    end
end

local function ClearCode()
    SpellInputUI.CurrentCode = ""
    UpdateDisplay()
end

local function CastSpell()
    if #SpellInputUI.CurrentCode == 0 then
        return
    end
    
    local spellCastEvent = RemotesFolder:FindFirstChild("SpellCastRequested")
    if spellCastEvent then
        -- TODO: Add target selection for targeted spells
        spellCastEvent:FireServer(SpellInputUI.CurrentCode, nil)
    end
    
    ClearCode()
    SpellInputUI:Close()
end

function SpellInputUI:Open()
    SpellInputUI.IsOpen = true
    screenGui.Enabled = true
    ClearCode()
end

function SpellInputUI:Close()
    SpellInputUI.IsOpen = false
    screenGui.Enabled = false
end

function SpellInputUI:Toggle()
    if SpellInputUI.IsOpen then
        SpellInputUI:Close()
    else
        SpellInputUI:Open()
    end
end

-- ============================================================================
-- CONNECTIONS
-- ============================================================================

button0.MouseButton1Click:Connect(function()
    AddDigit("0")
end)

button1.MouseButton1Click:Connect(function()
    AddDigit("1")
end)

clearButton.MouseButton1Click:Connect(function()
    ClearCode()
end)

castButton.MouseButton1Click:Connect(function()
    CastSpell()
end)

closeButton.MouseButton1Click:Connect(function()
    SpellInputUI:Close()
end)

-- Keyboard input when open
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not SpellInputUI.IsOpen then return end
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.Zero or input.KeyCode == Enum.KeyCode.KeypadZero then
        AddDigit("0")
    elseif input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.KeypadOne then
        AddDigit("1")
    elseif input.KeyCode == Enum.KeyCode.Backspace then
        if #SpellInputUI.CurrentCode > 0 then
            SpellInputUI.CurrentCode = SpellInputUI.CurrentCode:sub(1, -2)
            UpdateDisplay()
        end
    elseif input.KeyCode == Enum.KeyCode.Return then
        CastSpell()
    elseif input.KeyCode == Enum.KeyCode.Escape then
        SpellInputUI:Close()
    end
end)

-- ============================================================================
-- REGISTER WITH CLIENT STATE
-- ============================================================================

if _G.ClientState then
    _G.ClientState.SpellInput = SpellInputUI
end

print("SpellInput: Initialized")

return SpellInputUI
