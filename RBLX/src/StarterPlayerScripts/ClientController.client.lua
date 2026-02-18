--[[
    ClientController.client.lua
    Client-side controller for input handling and UI coordination
    Place in: StarterPlayerScripts/
    
    Handles:
    - Input from player
    - Communication with server via remotes
    - Coordinating UI updates
    - Camera control for DM/Player perspectives
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer

-- ============================================================================
-- WAIT FOR MODULES
-- ============================================================================

local Modules = ReplicatedStorage:WaitForChild("Modules", 10)
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local SpellBook = require(Modules:WaitForChild("SpellBook"))
local StatusEffects = require(Modules:WaitForChild("StatusEffects"))
local ClassData = require(Modules:WaitForChild("ClassData"))

-- ============================================================================
-- WAIT FOR REMOTES
-- ============================================================================

local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)

-- Helper to get remote events
local function GetEvent(name)
    return RemotesFolder:WaitForChild(name, 5)
end

local function GetFunction(name)
    return RemotesFolder:WaitForChild(name, 5)
end

-- ============================================================================
-- CLIENT STATE
-- ============================================================================

local ClientState = {
    IsDM = false,
    SessionState = "WAITING_FOR_DM",
    InCombat = false,
    IsMyTurn = false,
    IsAnchored = false,
    CharacterData = nil,
    
    -- UI References (set by GUI scripts)
    HUD = nil,
    SpellInput = nil,
    InventoryUI = nil,
    DMGUI = nil,
}

-- Make state accessible globally for UI scripts
_G.ClientState = ClientState

-- ============================================================================
-- SESSION STATE HANDLING
-- ============================================================================

local function OnSessionStateChanged(newState)
    print("ClientController: Session state changed to " .. newState)
    ClientState.SessionState = newState
    
    -- Update UI based on state
    if ClientState.HUD then
        ClientState.HUD:UpdateState(newState)
    end
    
    if newState == GameConfig.GameState.WAITING_FOR_DM then
        -- Show "Waiting for DM" message
        StarterGui:SetCore("SendNotification", {
            Title = "Session Status",
            Text = "Waiting for Dungeon Master...",
            Duration = 5,
        })
    elseif newState == GameConfig.GameState.COMBAT then
        ClientState.InCombat = true
    else
        ClientState.InCombat = false
    end
end

local function OnDMJoined(dmName)
    print("ClientController: DM joined - " .. dmName)
    
    StarterGui:SetCore("SendNotification", {
        Title = "DM Joined",
        Text = dmName .. " is now the Dungeon Master!",
        Duration = 3,
    })
end

local function OnSessionEnded(reason)
    print("ClientController: Session ended - " .. reason)
    ClientState.InCombat = false
    ClientState.IsMyTurn = false
    
    StarterGui:SetCore("SendNotification", {
        Title = "Session Ended",
        Text = reason,
        Duration = 5,
    })
end

-- ============================================================================
-- COMBAT HANDLING
-- ============================================================================

local function OnCombatStarted(combatants)
    print("ClientController: Combat started!")
    ClientState.InCombat = true
    
    StarterGui:SetCore("SendNotification", {
        Title = "Combat!",
        Text = "Combat has begun!",
        Duration = 2,
    })
end

local function OnCombatEnded()
    print("ClientController: Combat ended")
    ClientState.InCombat = false
    ClientState.IsMyTurn = false
end

local function OnTurnChanged(playerName, turnIndex)
    print("ClientController: Turn changed to " .. playerName)
    ClientState.IsMyTurn = (playerName == player.Name)
    
    if ClientState.IsMyTurn then
        StarterGui:SetCore("SendNotification", {
            Title = "Your Turn!",
            Text = "It's your turn to act!",
            Duration = 2,
        })
    end
    
    if ClientState.HUD then
        ClientState.HUD:UpdateTurn(playerName, ClientState.IsMyTurn)
    end
end

local function OnPlayerAnchored(playerName, anchored)
    if playerName == player.Name then
        ClientState.IsAnchored = anchored
    end
end

-- ============================================================================
-- SPELL HANDLING
-- ============================================================================

local function OnSpellCastResult(data)
    print("ClientController: Spell cast - " .. data.SpellName .. " by " .. data.Caster)
    
    -- Show spell cast notification
    if data.Caster == player.Name then
        if data.Success then
            StarterGui:SetCore("SendNotification", {
                Title = "Spell Cast",
                Text = data.SpellName .. " cast successfully!",
                Duration = 2,
            })
        end
    end
end

local function OnInvalidSpellCast(data)
    print("ClientController: Invalid spell - " .. data.Reason)
    
    StarterGui:SetCore("SendNotification", {
        Title = "Spell Failed",
        Text = data.Reason .. "\nMana penalty: " .. data.ManaPenalty,
        Duration = 3,
    })
    
    if data.Backlash then
        StarterGui:SetCore("SendNotification", {
            Title = "Backlash!",
            Text = "You suffer from " .. data.Backlash.Name,
            Duration = 3,
        })
    end
end

-- ============================================================================
-- STAT UPDATES
-- ============================================================================

local function OnHPChanged(currentHP, maxHP)
    if ClientState.HUD then
        ClientState.HUD:UpdateHP(currentHP, maxHP)
    end
end

local function OnManaChanged(currentMana, maxMana)
    if ClientState.HUD then
        ClientState.HUD:UpdateMana(currentMana, maxMana)
    end
end

local function OnGoldChanged(gold)
    if ClientState.HUD then
        ClientState.HUD:UpdateGold(gold)
    end
end

-- ============================================================================
-- STATUS EFFECTS
-- ============================================================================

local function OnStatusApplied(data)
    if data.Player == player.Name then
        StarterGui:SetCore("SendNotification", {
            Title = "Status Effect",
            Text = data.Status .. " applied!",
            Duration = 2,
        })
    end
    
    if ClientState.HUD then
        ClientState.HUD:AddStatus(data)
    end
end

local function OnStatusRemoved(data)
    if data.Player == player.Name then
        -- Notification for status removal
    end
    
    if ClientState.HUD then
        ClientState.HUD:RemoveStatus(data.Status)
    end
end

-- ============================================================================
-- INVENTORY
-- ============================================================================

local function OnInventoryUpdated(inventory)
    if ClientState.InventoryUI then
        ClientState.InventoryUI:UpdateInventory(inventory)
    end
end

local function OnItemPickedUp(item)
    StarterGui:SetCore("SendNotification", {
        Title = "Item Acquired",
        Text = "Received: " .. item.Name,
        Duration = 2,
    })
end

-- ============================================================================
-- DEATH/REVIVAL
-- ============================================================================

local function OnCharacterDied()
    print("ClientController: You have died!")
    
    StarterGui:SetCore("SendNotification", {
        Title = "You Died",
        Text = "You have fallen in battle...",
        Duration = 5,
    })
    
    if ClientState.HUD then
        ClientState.HUD:SetDead(true)
    end
end

local function OnCharacterRevived()
    print("ClientController: You have been revived!")
    
    StarterGui:SetCore("SendNotification", {
        Title = "Revived!",
        Text = "You have been brought back!",
        Duration = 3,
    })
    
    if ClientState.HUD then
        ClientState.HUD:SetDead(false)
    end
end

-- ============================================================================
-- DICE
-- ============================================================================

local function OnDiceRollStarted(data)
    print("ClientController: Dice roll started by " .. data.Roller)
end

local function OnDiceRollResult(data)
    print("ClientController: Dice roll result - " .. data.FinalResult)
    
    local overrideText = data.Overridden and " (modified)" or ""
    
    StarterGui:SetCore("SendNotification", {
        Title = "Dice Roll",
        Text = data.Roller .. " rolled " .. data.FinalResult .. overrideText,
        Duration = 3,
    })
end

-- ============================================================================
-- AREA REVEAL
-- ============================================================================

local function OnAreaRevealed(areaName)
    print("ClientController: Area revealed - " .. areaName)
    
    StarterGui:SetCore("SendNotification", {
        Title = "Area Revealed",
        Text = "The " .. areaName .. " is now visible!",
        Duration = 3,
    })
end

-- ============================================================================
-- INPUT HANDLING
-- ============================================================================

local function OnInputBegan(input, gameProcessed)
    if gameProcessed then return end
    
    -- End turn with E key during combat
    if input.KeyCode == Enum.KeyCode.E then
        if ClientState.InCombat and ClientState.IsMyTurn then
            local event = GetEvent("PlayerAction")
            if event then
                event:FireServer("EndTurn")
            end
        end
    end
    
    -- Open inventory with I key
    if input.KeyCode == Enum.KeyCode.I then
        if ClientState.InventoryUI then
            ClientState.InventoryUI:Toggle()
        end
    end
    
    -- Open spell input with C key
    if input.KeyCode == Enum.KeyCode.C then
        if ClientState.SpellInput then
            ClientState.SpellInput:Toggle()
        end
    end
end

UserInputService.InputBegan:Connect(OnInputBegan)

-- ============================================================================
-- REMOTE CONNECTIONS
-- ============================================================================

local function ConnectRemotes()
    -- Session events
    local sessionStateChanged = GetEvent("SessionStateChanged")
    if sessionStateChanged then
        sessionStateChanged.OnClientEvent:Connect(OnSessionStateChanged)
    end
    
    local dmJoined = GetEvent("DMJoined")
    if dmJoined then
        dmJoined.OnClientEvent:Connect(OnDMJoined)
    end
    
    local sessionEnded = GetEvent("SessionEnded")
    if sessionEnded then
        sessionEnded.OnClientEvent:Connect(OnSessionEnded)
    end
    
    -- Combat events
    local combatStarted = GetEvent("CombatStarted")
    if combatStarted then
        combatStarted.OnClientEvent:Connect(OnCombatStarted)
    end
    
    local combatEnded = GetEvent("CombatEnded")
    if combatEnded then
        combatEnded.OnClientEvent:Connect(OnCombatEnded)
    end
    
    local turnChanged = GetEvent("TurnChanged")
    if turnChanged then
        turnChanged.OnClientEvent:Connect(OnTurnChanged)
    end
    
    local playerAnchored = GetEvent("PlayerAnchored")
    if playerAnchored then
        playerAnchored.OnClientEvent:Connect(OnPlayerAnchored)
    end
    
    -- Spell events
    local spellCastResult = GetEvent("SpellCastResult")
    if spellCastResult then
        spellCastResult.OnClientEvent:Connect(OnSpellCastResult)
    end
    
    local invalidSpellCast = GetEvent("InvalidSpellCast")
    if invalidSpellCast then
        invalidSpellCast.OnClientEvent:Connect(OnInvalidSpellCast)
    end
    
    -- Stat events
    local hpChanged = GetEvent("HPChanged")
    if hpChanged then
        hpChanged.OnClientEvent:Connect(OnHPChanged)
    end
    
    local manaChanged = GetEvent("ManaChanged")
    if manaChanged then
        manaChanged.OnClientEvent:Connect(OnManaChanged)
    end
    
    local goldChanged = GetEvent("GoldChanged")
    if goldChanged then
        goldChanged.OnClientEvent:Connect(OnGoldChanged)
    end
    
    -- Status events
    local statusApplied = GetEvent("StatusApplied")
    if statusApplied then
        statusApplied.OnClientEvent:Connect(OnStatusApplied)
    end
    
    local statusRemoved = GetEvent("StatusRemoved")
    if statusRemoved then
        statusRemoved.OnClientEvent:Connect(OnStatusRemoved)
    end
    
    -- Inventory events
    local inventoryUpdated = GetEvent("InventoryUpdated")
    if inventoryUpdated then
        inventoryUpdated.OnClientEvent:Connect(OnInventoryUpdated)
    end
    
    local itemPickedUp = GetEvent("ItemPickedUp")
    if itemPickedUp then
        itemPickedUp.OnClientEvent:Connect(OnItemPickedUp)
    end
    
    -- Death events
    local characterDied = GetEvent("CharacterDied")
    if characterDied then
        characterDied.OnClientEvent:Connect(OnCharacterDied)
    end
    
    local characterRevived = GetEvent("CharacterRevived")
    if characterRevived then
        characterRevived.OnClientEvent:Connect(OnCharacterRevived)
    end
    
    -- Dice events
    local diceRollStarted = GetEvent("DiceRollStarted")
    if diceRollStarted then
        diceRollStarted.OnClientEvent:Connect(OnDiceRollStarted)
    end
    
    local diceRollResult = GetEvent("DiceRollResult")
    if diceRollResult then
        diceRollResult.OnClientEvent:Connect(OnDiceRollResult)
    end
    
    -- Area events
    local areaRevealed = GetEvent("AreaRevealed")
    if areaRevealed then
        areaRevealed.OnClientEvent:Connect(OnAreaRevealed)
    end
end

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

local function Initialize()
    print("ClientController: Initializing...")
    
    -- Connect all remotes
    ConnectRemotes()
    
    -- Get initial session state
    local getSessionState = GetFunction("GetSessionState")
    if getSessionState then
        local state = getSessionState:InvokeServer()
        if state then
            ClientState.IsDM = state.IsDM
            ClientState.SessionState = state.State
            
            if ClientState.IsDM then
                print("ClientController: You are the DM!")
            end
        end
    end
    
    -- Get character data
    local getCharacterData = GetFunction("GetCharacterData")
    if getCharacterData then
        ClientState.CharacterData = getCharacterData:InvokeServer()
    end
    
    print("ClientController: Initialized!")
    print("  Press I for Inventory")
    print("  Press C for Spell Casting")
    print("  Press E to End Turn (in combat)")
end

Initialize()
