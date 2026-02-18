--[[
    Main.server.lua
    Server entry point - initializes all game systems
    Place in: ServerScriptService/
    
    This is the main server script that bootstraps the entire game.
    It initializes all managers in the correct order and handles
    player connections.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ============================================================================
-- WAIT FOR REPLICATEDSTORAGE MODULES
-- ============================================================================

local Modules = ReplicatedStorage:WaitForChild("Modules", 10)
if not Modules then
    error("Main: Could not find ReplicatedStorage/Modules folder!")
end

-- Load shared modules
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local SpellBook = require(Modules:WaitForChild("SpellBook"))
local StatusEffects = require(Modules:WaitForChild("StatusEffects"))

-- ============================================================================
-- LOAD SERVER MANAGERS
-- ============================================================================

local ServerScriptService = game:GetService("ServerScriptService")

local DataManager = require(ServerScriptService:WaitForChild("DataManager"))
local SessionManager = require(ServerScriptService:WaitForChild("SessionManager"))
local CombatManager = require(ServerScriptService:WaitForChild("CombatManager"))
local DiceManager = require(ServerScriptService:WaitForChild("DiceManager"))
local SpellManager = require(ServerScriptService:WaitForChild("SpellManager"))
local StatusManager = require(ServerScriptService:WaitForChild("StatusManager"))
local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager"))
local ItemCreator = require(ServerScriptService:WaitForChild("ItemCreator"))
local AreaManager = require(ServerScriptService:WaitForChild("AreaManager"))

-- ============================================================================
-- INITIALIZATION ORDER
-- ============================================================================

print("===========================================")
print("DM-Controlled D&D Session System")
print("Initializing server...")
print("===========================================")

-- 1. Session Manager (creates remotes, handles DM detection)
SessionManager.Initialize()

-- 2. Dice Manager (needed by combat and spells)
DiceManager.Initialize(SessionManager)

-- 3. Status Manager (needed by combat and inventory)
StatusManager.Initialize(SessionManager, DataManager)

-- 4. Combat Manager (uses dice and status)
CombatManager.Initialize(SessionManager, DataManager, DiceManager, StatusManager)

-- 5. Spell Manager (uses all above)
SpellManager.Initialize(SessionManager, DataManager, StatusManager, CombatManager, DiceManager)

-- 6. Inventory Manager
InventoryManager.Initialize(SessionManager, DataManager, StatusManager, CombatManager)

-- 7. Item Creator
ItemCreator.Initialize(SessionManager, InventoryManager)

-- 8. Area Manager
AreaManager.Initialize(SessionManager)

-- 9. Start autosave
DataManager.StartAutosave()

print("===========================================")
print("All systems initialized!")
print("Waiting for DM to start session...")
print("===========================================")

-- ============================================================================
-- PLAYER HANDLING
-- ============================================================================

local function OnPlayerAdded(player)
    print("Player joined: " .. player.Name)
    
    -- Load player data
    local data = DataManager.LoadData(player)
    
    if data then
        print("  - Loaded character: " .. (data.CharacterName or "Unnamed"))
        print("  - Classes: " .. #data.Classes)
        print("  - Gold: " .. data.Gold)
    end
    
    -- Check if player is DM
    if GameConfig.IsDM(player) then
        print("  - Player is a DM!")
    end
    
    -- Wait for character to spawn
    player.CharacterAdded:Connect(function(character)
        -- Ensure character is set up properly
        local humanoid = character:WaitForChild("Humanoid", 5)
        if humanoid then
            -- Set walk speed based on status effects
            local speedMod = StatusManager.GetSpeedModifier(player)
            humanoid.WalkSpeed = 16 * (1 + speedMod)
        end
    end)
end

local function OnPlayerRemoving(player)
    print("Player leaving: " .. player.Name)
    -- Data is saved automatically by DataManager.OnPlayerLeaving
end

-- Connect events
Players.PlayerAdded:Connect(OnPlayerAdded)
Players.PlayerRemoving:Connect(OnPlayerRemoving)

-- Handle already-connected players (in case script loads late)
for _, player in ipairs(Players:GetPlayers()) do
    spawn(function()
        OnPlayerAdded(player)
    end)
end

-- ============================================================================
-- DM HELPER FUNCTIONS (For testing in studio)
-- ============================================================================

-- These are global functions accessible via command bar for testing

_G.TestCombat = function()
    if SessionManager.IsSessionActive() then
        CombatManager.StartCombat()
        CombatManager.RollInitiative()
    else
        print("No active session!")
    end
end

_G.TestDice = function()
    local player = Players:GetPlayers()[1]
    if player then
        DiceManager.RollWithAnimation(player, 20, "Test Roll")
    end
end

_G.TestStatus = function(statusName)
    local player = Players:GetPlayers()[1]
    if player then
        StatusManager.ApplyStatus(player, statusName or "Burning", 3, 5, nil)
    end
end

_G.GiveItem = function(templateName)
    local player = Players:GetPlayers()[1]
    local dm = SessionManager.GetDM()
    if player and dm then
        local item = ItemCreator.CreateFromTemplate(templateName or "HealthPotion")
        if item then
            InventoryManager.GiveLoot(dm, player.Name, item)
        end
    end
end

print("Test commands available: _G.TestCombat(), _G.TestDice(), _G.TestStatus('Burning'), _G.GiveItem('HealthPotion')")
