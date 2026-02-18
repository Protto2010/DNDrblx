--[[
    InventoryUI.client.lua
    Inventory management interface
    Place in: StarterGui/InventoryUI/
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
-- CREATE UI
-- ============================================================================

local InventoryUI = {}
InventoryUI.IsOpen = false
InventoryUI.Items = {}
InventoryUI.SelectedItem = nil

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "InventoryUI"
screenGui.ResetOnSpawn = false
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 400, 0, 450)
mainFrame.Position = UDim2.new(0.5, -200, 0.5, -225)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 25, 20)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = mainFrame

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 40)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(200, 180, 140)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 20
titleLabel.Text = "INVENTORY"
titleLabel.Parent = mainFrame

-- Weight Display
local weightLabel = Instance.new("TextLabel")
weightLabel.Name = "WeightLabel"
weightLabel.Size = UDim2.new(0.5, 0, 0, 25)
weightLabel.Position = UDim2.new(0.05, 0, 0, 35)
weightLabel.BackgroundTransparency = 1
weightLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
weightLabel.TextXAlignment = Enum.TextXAlignment.Left
weightLabel.Font = Enum.Font.Gotham
weightLabel.TextSize = 12
weightLabel.Text = "Weight: 0 / 40"
weightLabel.Parent = mainFrame

-- Items Container
local itemsScroll = Instance.new("ScrollingFrame")
itemsScroll.Name = "ItemsScroll"
itemsScroll.Size = UDim2.new(0.95, 0, 0, 280)
itemsScroll.Position = UDim2.new(0.025, 0, 0, 65)
itemsScroll.BackgroundColor3 = Color3.fromRGB(20, 15, 10)
itemsScroll.BorderSizePixel = 0
itemsScroll.ScrollBarThickness = 6
itemsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
itemsScroll.Parent = mainFrame

local itemsCorner = Instance.new("UICorner")
itemsCorner.CornerRadius = UDim.new(0, 8)
itemsCorner.Parent = itemsScroll

local itemsLayout = Instance.new("UIListLayout")
itemsLayout.Padding = UDim.new(0, 4)
itemsLayout.Parent = itemsScroll

local itemsPadding = Instance.new("UIPadding")
itemsPadding.PaddingAll = UDim.new(0, 5)
itemsPadding.Parent = itemsScroll

-- Item Details Panel
local detailsFrame = Instance.new("Frame")
detailsFrame.Name = "DetailsFrame"
detailsFrame.Size = UDim2.new(0.95, 0, 0, 80)
detailsFrame.Position = UDim2.new(0.025, 0, 0, 355)
detailsFrame.BackgroundColor3 = Color3.fromRGB(25, 20, 15)
detailsFrame.BorderSizePixel = 0
detailsFrame.Parent = mainFrame

local detailsCorner = Instance.new("UICorner")
detailsCorner.CornerRadius = UDim.new(0, 8)
detailsCorner.Parent = detailsFrame

local detailsLabel = Instance.new("TextLabel")
detailsLabel.Name = "DetailsLabel"
detailsLabel.Size = UDim2.new(0.65, 0, 1, 0)
detailsLabel.BackgroundTransparency = 1
detailsLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
detailsLabel.TextWrapped = true
detailsLabel.TextXAlignment = Enum.TextXAlignment.Left
detailsLabel.TextYAlignment = Enum.TextYAlignment.Top
detailsLabel.Font = Enum.Font.Gotham
detailsLabel.TextSize = 11
detailsLabel.Text = "Select an item..."
detailsLabel.Parent = detailsFrame

local detailsPadding = Instance.new("UIPadding")
detailsPadding.PaddingAll = UDim.new(0, 8)
detailsPadding.Parent = detailsLabel

-- Use Button
local useButton = Instance.new("TextButton")
useButton.Name = "UseButton"
useButton.Size = UDim2.new(0.3, -10, 0.8, 0)
useButton.Position = UDim2.new(0.7, 5, 0.1, 0)
useButton.BackgroundColor3 = Color3.fromRGB(50, 100, 50)
useButton.TextColor3 = Color3.new(1, 1, 1)
useButton.Font = Enum.Font.GothamBold
useButton.TextSize = 14
useButton.Text = "USE"
useButton.Visible = false
useButton.Parent = detailsFrame

local useCorner = Instance.new("UICorner")
useCorner.CornerRadius = UDim.new(0, 6)
useCorner.Parent = useButton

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

local function CreateItemEntry(item)
    local entry = Instance.new("TextButton")
    entry.Name = "Item_" .. (item.InstanceId or "unknown")
    entry.Size = UDim2.new(1, -10, 0, 40)
    entry.BackgroundColor3 = GameConfig.RarityColors[item.Rarity] or Color3.fromRGB(100, 100, 100)
    entry.BackgroundTransparency = 0.7
    entry.BorderSizePixel = 0
    entry.AutoButtonColor = true
    entry.Parent = itemsScroll
    
    local entryCorner = Instance.new("UICorner")
    entryCorner.CornerRadius = UDim.new(0, 6)
    entryCorner.Parent = entry
    
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(0.7, 0, 0.6, 0)
    nameLabel.Position = UDim2.new(0.02, 0, 0.1, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.TextColor3 = Color3.new(1, 1, 1)
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 13
    nameLabel.Text = item.Name or "Unknown"
    nameLabel.Parent = entry
    
    local typeLabel = Instance.new("TextLabel")
    typeLabel.Size = UDim2.new(0.7, 0, 0.4, 0)
    typeLabel.Position = UDim2.new(0.02, 0, 0.55, 0)
    typeLabel.BackgroundTransparency = 1
    typeLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    typeLabel.TextXAlignment = Enum.TextXAlignment.Left
    typeLabel.Font = Enum.Font.Gotham
    typeLabel.TextSize = 10
    typeLabel.Text = (item.Type or "Item") .. " | " .. (item.Weight or 0) .. " lbs"
    typeLabel.Parent = entry
    
    entry.MouseButton1Click:Connect(function()
        InventoryUI:SelectItem(item)
    end)
    
    return entry
end

function InventoryUI:UpdateInventory(inventory)
    -- Clear existing
    for _, child in ipairs(itemsScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    
    InventoryUI.Items = inventory or {}
    
    -- Create entries
    for _, item in ipairs(InventoryUI.Items) do
        CreateItemEntry(item)
    end
    
    -- Update canvas size
    local count = #InventoryUI.Items
    itemsScroll.CanvasSize = UDim2.new(0, 0, 0, count * 44)
    
    -- Update weight
    InventoryUI:UpdateWeight()
end

function InventoryUI:UpdateWeight()
    local getInventory = RemotesFolder:FindFirstChild("GetInventory")
    if getInventory then
        local data = getInventory:InvokeServer()
        if data then
            weightLabel.Text = "Weight: " .. math.floor(data.CurrentWeight) .. " / " .. data.MaxWeight
            
            -- Color based on weight
            local ratio = data.CurrentWeight / data.MaxWeight
            if ratio > 1 then
                weightLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
            elseif ratio > 0.8 then
                weightLabel.TextColor3 = Color3.fromRGB(255, 200, 100)
            else
                weightLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
            end
        end
    end
end

function InventoryUI:SelectItem(item)
    InventoryUI.SelectedItem = item
    
    local details = item.Name .. "\n"
    details = details .. "Type: " .. (item.Type or "Unknown") .. "\n"
    details = details .. "Rarity: " .. (item.Rarity or "Common") .. "\n"
    details = details .. "Weight: " .. (item.Weight or 0) .. " lbs\n"
    
    if item.Description then
        details = details .. "\n" .. item.Description
    end
    
    detailsLabel.Text = details
    
    -- Show use button for consumables
    useButton.Visible = (item.Type == GameConfig.ItemType.CONSUMABLE)
end

function InventoryUI:UseSelectedItem()
    if not InventoryUI.SelectedItem then return end
    
    local useItemEvent = RemotesFolder:FindFirstChild("PlayerUseItem")
    if useItemEvent then
        useItemEvent:FireServer(InventoryUI.SelectedItem.InstanceId, nil)
    end
    
    InventoryUI.SelectedItem = nil
    detailsLabel.Text = "Select an item..."
    useButton.Visible = false
end

function InventoryUI:Open()
    InventoryUI.IsOpen = true
    screenGui.Enabled = true
    
    -- Fetch latest inventory
    local getInventory = RemotesFolder:FindFirstChild("GetInventory")
    if getInventory then
        local data = getInventory:InvokeServer()
        if data then
            InventoryUI:UpdateInventory(data.Inventory)
        end
    end
end

function InventoryUI:Close()
    InventoryUI.IsOpen = false
    screenGui.Enabled = false
end

function InventoryUI:Toggle()
    if InventoryUI.IsOpen then
        InventoryUI:Close()
    else
        InventoryUI:Open()
    end
end

-- ============================================================================
-- CONNECTIONS
-- ============================================================================

useButton.MouseButton1Click:Connect(function()
    InventoryUI:UseSelectedItem()
end)

closeButton.MouseButton1Click:Connect(function()
    InventoryUI:Close()
end)

-- ============================================================================
-- REGISTER WITH CLIENT STATE
-- ============================================================================

if _G.ClientState then
    _G.ClientState.InventoryUI = InventoryUI
end

print("InventoryUI: Initialized")

return InventoryUI
