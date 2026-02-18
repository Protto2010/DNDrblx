--[[
    RemoteSetup.lua
    Creates and organizes all RemoteEvents and RemoteFunctions
    Place in: ReplicatedStorage/Remotes/
    
    This module should be required by the server to create remotes,
    then by clients to access them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteSetup = {}

-- Remote containers
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
    remotesFolder = Instance.new("Folder")
    remotesFolder.Name = "Remotes"
    remotesFolder.Parent = ReplicatedStorage
end

-- ============================================================================
-- REMOTE DEFINITIONS
-- ============================================================================

local remoteEvents = {
    -- Session Events
    "SessionStateChanged",      -- Server -> Client: Session state updates
    "DMJoined",                 -- Server -> Client: DM has joined
    "DMLeft",                   -- Server -> Client: DM has left
    "SessionEnded",             -- Server -> Client: Session ended

    -- Combat Events
    "CombatStarted",            -- Server -> Client: Combat initiated
    "CombatEnded",              -- Server -> Client: Combat ended
    "TurnChanged",              -- Server -> Client: Active player changed
    "PlayerAnchored",           -- Server -> Client: Player anchor state changed
    "DamageDealt",              -- Server -> Client: Damage event
    "InitiativeRolled",         -- Server -> Client: Initiative results

    -- Dice Events
    "DiceRollRequested",        -- Client -> Server: Request dice roll
    "DiceRollStarted",          -- Server -> Client: Dice animation start
    "DiceRollResult",           -- Server -> Client: Dice roll result
    "DiceOverridden",           -- Server -> Client: DM overrode dice (DM only visible)

    -- Spell Events
    "SpellCastRequested",       -- Client -> Server: Request spell cast
    "SpellCastResult",          -- Server -> Client: Spell cast result
    "SpellEffectApplied",       -- Server -> Client: Spell effect visuals
    "InvalidSpellCast",         -- Server -> Client: Invalid binary code

    -- Status Events
    "StatusApplied",            -- Server -> Client: Status effect applied
    "StatusRemoved",            -- Server -> Client: Status effect removed
    "StatusTick",               -- Server -> Client: Status effect tick

    -- Inventory Events
    "InventoryUpdated",         -- Server -> Client: Inventory changed
    "ItemPickedUp",             -- Server -> Client: Item picked up
    "ItemDropped",              -- Server -> Client: Item dropped
    "ItemUsed",                 -- Server -> Client: Item used
    "LootDistributed",          -- Server -> Client: DM distributed loot

    -- Character Events
    "StatsUpdated",             -- Server -> Client: Stats changed
    "HPChanged",                -- Server -> Client: HP changed
    "ManaChanged",              -- Server -> Client: Mana changed
    "XPGained",                 -- Server -> Client: XP gained
    "LevelUp",                  -- Server -> Client: Level up
    "GoldChanged",              -- Server -> Client: Gold changed
    "CharacterDied",            -- Server -> Client: Character died
    "CharacterRevived",         -- Server -> Client: Character revived

    -- Area Events
    "AreaRevealed",             -- Server -> Client: Area revealed by DM
    "AreaHidden",               -- Server -> Client: Area hidden by DM

    -- DM Control Events (DM -> Server)
    "DMSetTurn",                -- Client -> Server: DM sets active turn
    "DMAnchorPlayer",           -- Client -> Server: DM anchors player
    "DMApplyStatus",            -- Client -> Server: DM applies status
    "DMModifyHP",               -- Client -> Server: DM modifies HP
    "DMModifyMana",             -- Client -> Server: DM modifies Mana
    "DMSpawnItem",              -- Client -> Server: DM creates item
    "DMRevealArea",             -- Client -> Server: DM reveals area
    "DMOverrideDice",           -- Client -> Server: DM overrides dice
    "DMSetGameState",           -- Client -> Server: DM changes state
    "DMGiveLoot",               -- Client -> Server: DM gives loot
    "DMStartCombat",            -- Client -> Server: DM starts combat
    "DMEndCombat",              -- Client -> Server: DM ends combat

    -- Player Actions (Player -> Server)
    "PlayerAction",             -- Client -> Server: Generic player action
    "PlayerMove",               -- Client -> Server: Player movement
    "PlayerInteract",           -- Client -> Server: Interaction request
    "PlayerUseItem",            -- Client -> Server: Use inventory item

    -- UI Events
    "ShowNotification",         -- Server -> Client: Show notification
    "UpdateHUD",                -- Server -> Client: Update HUD elements
    "ShowDiceUI",               -- Server -> Client: Show dice UI
    "HideDiceUI",               -- Server -> Client: Hide dice UI
}

local remoteFunctions = {
    -- Data Functions
    "GetCharacterData",         -- Get player's character data
    "GetSessionState",          -- Get current session state
    "GetCombatState",           -- Get current combat state
    "GetInventory",             -- Get player's inventory
    "GetRevealedAreas",         -- Get list of revealed areas

    -- Validation Functions
    "ValidateSpellCode",        -- Check if spell code is valid
    "ValidateAction",           -- Check if action is allowed

    -- DM Functions
    "GetAllPlayerData",         -- DM: Get all player data
    "GetAllItems",              -- DM: Get all spawnable items
    "GetAllStatuses",           -- DM: Get all status effects
}

-- ============================================================================
-- CREATE REMOTES
-- ============================================================================

function RemoteSetup.Initialize()
    -- Create RemoteEvents
    for _, name in ipairs(remoteEvents) do
        if not remotesFolder:FindFirstChild(name) then
            local remote = Instance.new("RemoteEvent")
            remote.Name = name
            remote.Parent = remotesFolder
        end
    end

    -- Create RemoteFunctions
    for _, name in ipairs(remoteFunctions) do
        if not remotesFolder:FindFirstChild(name) then
            local remote = Instance.new("RemoteFunction")
            remote.Name = name
            remote.Parent = remotesFolder
        end
    end

    return remotesFolder
end

-- ============================================================================
-- GET REMOTE
-- ============================================================================

function RemoteSetup.GetEvent(name)
    return remotesFolder:FindFirstChild(name)
end

function RemoteSetup.GetFunction(name)
    return remotesFolder:FindFirstChild(name)
end

-- ============================================================================
-- WAIT FOR REMOTE (Client-side)
-- ============================================================================

function RemoteSetup.WaitForEvent(name, timeout)
    timeout = timeout or 10
    return remotesFolder:WaitForChild(name, timeout)
end

function RemoteSetup.WaitForFunction(name, timeout)
    timeout = timeout or 10
    return remotesFolder:WaitForChild(name, timeout)
end

-- ============================================================================
-- FIRE HELPERS (Server-side)
-- ============================================================================

function RemoteSetup.FireClient(eventName, player, ...)
    local event = remotesFolder:FindFirstChild(eventName)
    if event and event:IsA("RemoteEvent") then
        event:FireClient(player, ...)
    else
        warn("RemoteSetup: Event not found - " .. eventName)
    end
end

function RemoteSetup.FireAllClients(eventName, ...)
    local event = remotesFolder:FindFirstChild(eventName)
    if event and event:IsA("RemoteEvent") then
        event:FireAllClients(...)
    else
        warn("RemoteSetup: Event not found - " .. eventName)
    end
end

-- ============================================================================
-- CONNECT HELPERS
-- ============================================================================

function RemoteSetup.OnServerEvent(eventName, callback)
    local event = remotesFolder:FindFirstChild(eventName)
    if event and event:IsA("RemoteEvent") then
        return event.OnServerEvent:Connect(callback)
    else
        warn("RemoteSetup: Event not found - " .. eventName)
    end
end

function RemoteSetup.OnClientEvent(eventName, callback)
    local event = remotesFolder:FindFirstChild(eventName)
    if event and event:IsA("RemoteEvent") then
        return event.OnClientEvent:Connect(callback)
    else
        warn("RemoteSetup: Event not found - " .. eventName)
    end
end

function RemoteSetup.OnServerInvoke(funcName, callback)
    local func = remotesFolder:FindFirstChild(funcName)
    if func and func:IsA("RemoteFunction") then
        func.OnServerInvoke = callback
    else
        warn("RemoteSetup: Function not found - " .. funcName)
    end
end

return RemoteSetup
