--[[
    CombatManager.lua
    Handles turn-based combat system
    Place in: ServerScriptService/
    
    Features:
    - Turn order management
    - Player anchoring during combat
    - Initiative rolls (dice-based)
    - Damage calculation
    - DM control over all combat aspects
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local CombatManager = {}
CombatManager.__index = CombatManager

-- Dependencies (set during initialization)
local SessionManager
local DataManager
local DiceManager
local StatusManager

-- ============================================================================
-- STATE
-- ============================================================================

local inCombat = false
local combatants = {} -- List of players in combat order
local currentTurnIndex = 1
local anchoredPlayers = {} -- PlayerId -> bool
local initiativeResults = {} -- PlayerId -> roll result

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function CombatManager.Initialize(sessionMgr, dataMgr, diceMgr, statusMgr)
    SessionManager = sessionMgr
    DataManager = dataMgr
    DiceManager = diceMgr
    StatusManager = statusMgr
    
    -- Set up remote handlers
    CombatManager.SetupRemotes()
    
    -- Listen for state changes
    SessionManager.OnStateChange(function(oldState, newState)
        if newState == GameConfig.GameState.COMBAT then
            -- Combat started via state change
        elseif oldState == GameConfig.GameState.COMBAT then
            CombatManager.EndCombat()
        end
    end)
    
    print("CombatManager: Initialized")
end

-- ============================================================================
-- COMBAT FLOW
-- ============================================================================

function CombatManager.StartCombat(playerList)
    if inCombat then
        warn("CombatManager: Combat already in progress")
        return false
    end
    
    -- Use all players if no list provided
    if not playerList or #playerList == 0 then
        playerList = Players:GetPlayers()
    end
    
    -- Filter out DM from combatants
    combatants = {}
    for _, player in ipairs(playerList) do
        if not SessionManager.IsDM(player) then
            table.insert(combatants, player)
        end
    end
    
    if #combatants == 0 then
        warn("CombatManager: No valid combatants")
        return false
    end
    
    inCombat = true
    currentTurnIndex = 1
    initiativeResults = {}
    
    -- Anchor all combatants
    for _, player in ipairs(combatants) do
        CombatManager.AnchorPlayer(player, true)
    end
    
    -- Notify clients
    local combatantNames = {}
    for _, p in ipairs(combatants) do
        table.insert(combatantNames, p.Name)
    end
    RemoteSetup.FireAllClients("CombatStarted", combatantNames)
    
    print("CombatManager: Combat started with " .. #combatants .. " combatants")
    return true
end

function CombatManager.EndCombat()
    if not inCombat then
        return
    end
    
    -- Unanchor all players
    for _, player in ipairs(combatants) do
        CombatManager.AnchorPlayer(player, false)
    end
    
    -- Reset state
    inCombat = false
    combatants = {}
    currentTurnIndex = 1
    initiativeResults = {}
    
    -- Notify clients
    RemoteSetup.FireAllClients("CombatEnded")
    
    print("CombatManager: Combat ended")
end

-- ============================================================================
-- INITIATIVE
-- ============================================================================

function CombatManager.RollInitiative()
    if not inCombat then
        warn("CombatManager: Not in combat")
        return
    end
    
    initiativeResults = {}
    
    -- Roll for each combatant
    for _, player in ipairs(combatants) do
        local roll = DiceManager.Roll(GameConfig.DICE_SIDES)
        local data = DataManager.GetData(player)
        local bonus = 0
        
        -- Add dexterity/charisma bonus if applicable
        if data and data.Stats then
            bonus = math.floor(data.Stats.Charisma / 2) -- Simple bonus calculation
        end
        
        initiativeResults[player.UserId] = roll + bonus
    end
    
    -- Sort combatants by initiative (highest first)
    table.sort(combatants, function(a, b)
        local initA = initiativeResults[a.UserId] or 0
        local initB = initiativeResults[b.UserId] or 0
        return initA > initB
    end)
    
    -- Reset turn to first player
    currentTurnIndex = 1
    
    -- Build results for clients
    local results = {}
    for i, player in ipairs(combatants) do
        results[i] = {
            PlayerName = player.Name,
            Roll = initiativeResults[player.UserId],
            Order = i
        }
    end
    
    -- Notify clients
    RemoteSetup.FireAllClients("InitiativeRolled", results)
    
    -- Notify first player's turn
    CombatManager.NotifyTurnChange()
    
    return results
end

-- ============================================================================
-- TURN MANAGEMENT
-- ============================================================================

function CombatManager.GetCurrentTurnPlayer()
    if not inCombat or #combatants == 0 then
        return nil
    end
    return combatants[currentTurnIndex]
end

function CombatManager.NextTurn()
    if not inCombat then
        return
    end
    
    -- Process end of turn for current player
    local currentPlayer = CombatManager.GetCurrentTurnPlayer()
    if currentPlayer and StatusManager then
        StatusManager.ProcessTurnEnd(currentPlayer)
    end
    
    -- Move to next player
    currentTurnIndex = currentTurnIndex + 1
    if currentTurnIndex > #combatants then
        currentTurnIndex = 1 -- Loop back to first player (new round)
    end
    
    -- Skip dead players
    local attempts = 0
    while attempts < #combatants do
        local player = combatants[currentTurnIndex]
        if player and StatusManager and StatusManager.HasStatus(player, "Dead") then
            currentTurnIndex = currentTurnIndex + 1
            if currentTurnIndex > #combatants then
                currentTurnIndex = 1
            end
            attempts = attempts + 1
        else
            break
        end
    end
    
    -- Process start of turn for new player
    local newPlayer = CombatManager.GetCurrentTurnPlayer()
    if newPlayer and StatusManager then
        StatusManager.ProcessTurnStart(newPlayer)
    end
    
    CombatManager.NotifyTurnChange()
end

function CombatManager.SetTurn(player)
    if not inCombat then
        return false
    end
    
    for i, combatant in ipairs(combatants) do
        if combatant == player then
            currentTurnIndex = i
            CombatManager.NotifyTurnChange()
            return true
        end
    end
    
    return false
end

function CombatManager.NotifyTurnChange()
    local currentPlayer = CombatManager.GetCurrentTurnPlayer()
    if currentPlayer then
        RemoteSetup.FireAllClients("TurnChanged", currentPlayer.Name, currentTurnIndex)
        
        -- Unanchor active player so they can act
        CombatManager.AnchorPlayer(currentPlayer, false)
    end
end

function CombatManager.IsPlayerTurn(player)
    local current = CombatManager.GetCurrentTurnPlayer()
    return current == player
end

-- ============================================================================
-- ANCHORING
-- ============================================================================

function CombatManager.AnchorPlayer(player, anchored)
    if not player or not player.Character then
        return
    end
    
    local humanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
    if humanoidRootPart then
        humanoidRootPart.Anchored = anchored
    end
    
    anchoredPlayers[player.UserId] = anchored
    
    -- Notify clients
    RemoteSetup.FireAllClients("PlayerAnchored", player.Name, anchored)
end

function CombatManager.IsPlayerAnchored(player)
    return anchoredPlayers[player.UserId] == true
end

-- ============================================================================
-- DAMAGE CALCULATION
-- ============================================================================

function CombatManager.CalculateDamage(attacker, target, baseDamage, diceRoll)
    local attackerData = DataManager.GetData(attacker)
    local targetData = DataManager.GetData(target)
    
    if not attackerData or not targetData then
        return 0
    end
    
    -- Get base damage from attacker's stats if not provided
    baseDamage = baseDamage or attackerData.Stats.BaseDamage
    
    -- Apply damage formula: (BaseDamage + d20) - TargetDefense
    local rawDamage = (baseDamage + diceRoll) - targetData.Stats.Defense
    
    -- Clamp minimum to 0
    local finalDamage = math.max(rawDamage, GameConfig.MIN_DAMAGE)
    
    -- Apply status modifiers (attacker)
    if StatusManager then
        local damageModifier = StatusManager.GetDamageModifier(attacker)
        finalDamage = math.floor(finalDamage * (1 + damageModifier))
    end
    
    return math.floor(finalDamage)
end

function CombatManager.DealDamage(attacker, target, damage, damageType)
    if not target then
        return 0
    end
    
    local targetData = DataManager.GetData(target)
    if not targetData then
        return 0
    end
    
    -- Check for shield absorption
    if StatusManager and StatusManager.HasStatus(target, "Shielded") then
        local shieldStrength = StatusManager.GetStatusStrength(target, "Shielded")
        if shieldStrength >= damage then
            StatusManager.ModifyStatusStrength(target, "Shielded", -damage)
            damage = 0
        else
            damage = damage - shieldStrength
            StatusManager.RemoveStatus(target, "Shielded")
        end
    end
    
    -- Apply damage
    local actualDamage = DataManager.ModifyHP(target, -damage)
    actualDamage = math.abs(actualDamage)
    
    -- Notify clients
    RemoteSetup.FireAllClients("DamageDealt", {
        Attacker = attacker and attacker.Name or "Environment",
        Target = target.Name,
        Damage = actualDamage,
        DamageType = damageType or "Physical",
        TargetHP = targetData.Stats.HP,
        TargetMaxHP = targetData.Stats.MaxHP,
    })
    
    -- Update HUD
    RemoteSetup.FireClient("HPChanged", target, targetData.Stats.HP, targetData.Stats.MaxHP)
    
    -- Check for death
    if targetData.Stats.HP <= 0 then
        CombatManager.HandleDeath(target)
    end
    
    return actualDamage
end

-- ============================================================================
-- DEATH & REVIVAL
-- ============================================================================

function CombatManager.HandleDeath(player)
    -- Apply Dead status
    if StatusManager then
        StatusManager.ApplyStatus(player, "Dead", 0, 1, nil) -- Permanent until revived
    end
    
    -- Anchor the player
    CombatManager.AnchorPlayer(player, true)
    
    -- Notify clients
    RemoteSetup.FireAllClients("CharacterDied", player.Name)
    RemoteSetup.FireClient("CharacterDied", player)
    
    print("CombatManager: " .. player.Name .. " has died")
end

function CombatManager.RevivePlayer(player, reviveHP)
    if not StatusManager then
        return false
    end
    
    -- Remove Dead status
    if StatusManager.HasStatus(player, "Dead") then
        StatusManager.RemoveStatus(player, "Dead")
    else
        return false -- Not dead
    end
    
    -- Set HP
    local data = DataManager.GetData(player)
    if data then
        reviveHP = reviveHP or math.floor(data.Stats.MaxHP * 0.25) -- Default 25% HP
        data.Stats.HP = math.clamp(reviveHP, 1, data.Stats.MaxHP)
        
        -- Update client
        RemoteSetup.FireClient("HPChanged", player, data.Stats.HP, data.Stats.MaxHP)
    end
    
    -- Unanchor if not in combat, or if it's their turn
    if not inCombat or CombatManager.IsPlayerTurn(player) then
        CombatManager.AnchorPlayer(player, false)
    end
    
    -- Notify clients
    RemoteSetup.FireAllClients("CharacterRevived", player.Name)
    
    print("CombatManager: " .. player.Name .. " has been revived")
    return true
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function CombatManager.SetupRemotes()
    -- DM starts combat
    RemoteSetup.OnServerEvent("DMStartCombat", function(player, playerNames)
        local valid, reason = SessionManager.ValidateDMAction(player, "StartCombat")
        if not valid then
            warn("CombatManager: " .. reason)
            return
        end
        
        -- Convert names to players if provided
        local playerList = nil
        if playerNames and #playerNames > 0 then
            playerList = {}
            for _, name in ipairs(playerNames) do
                local p = Players:FindFirstChild(name)
                if p then
                    table.insert(playerList, p)
                end
            end
        end
        
        CombatManager.StartCombat(playerList)
        CombatManager.RollInitiative()
    end)
    
    -- DM ends combat
    RemoteSetup.OnServerEvent("DMEndCombat", function(player)
        local valid, reason = SessionManager.ValidateDMAction(player, "EndCombat")
        if not valid then
            warn("CombatManager: " .. reason)
            return
        end
        
        CombatManager.EndCombat()
    end)
    
    -- DM sets turn
    RemoteSetup.OnServerEvent("DMSetTurn", function(player, targetPlayerName)
        local valid, reason = SessionManager.ValidateDMAction(player, "SetTurn")
        if not valid then
            warn("CombatManager: " .. reason)
            return
        end
        
        local targetPlayer = Players:FindFirstChild(targetPlayerName)
        if targetPlayer then
            CombatManager.SetTurn(targetPlayer)
        end
    end)
    
    -- DM anchors player
    RemoteSetup.OnServerEvent("DMAnchorPlayer", function(player, targetPlayerName, anchored)
        local valid, reason = SessionManager.ValidateDMAction(player, "AnchorPlayer")
        if not valid then
            warn("CombatManager: " .. reason)
            return
        end
        
        local targetPlayer = Players:FindFirstChild(targetPlayerName)
        if targetPlayer then
            CombatManager.AnchorPlayer(targetPlayer, anchored)
        end
    end)
    
    -- Player action (end turn, etc.)
    RemoteSetup.OnServerEvent("PlayerAction", function(player, actionType, actionData)
        if actionType == "EndTurn" then
            if CombatManager.IsPlayerTurn(player) then
                -- Re-anchor the current player before moving to next
                CombatManager.AnchorPlayer(player, true)
                CombatManager.NextTurn()
            else
                warn("CombatManager: " .. player.Name .. " tried to end turn but it's not their turn")
            end
        end
    end)
    
    -- Get combat state
    RemoteSetup.OnServerInvoke("GetCombatState", function(player)
        local currentPlayer = CombatManager.GetCurrentTurnPlayer()
        local combatantNames = {}
        for _, p in ipairs(combatants) do
            table.insert(combatantNames, p.Name)
        end
        
        return {
            InCombat = inCombat,
            Combatants = combatantNames,
            CurrentTurn = currentPlayer and currentPlayer.Name or nil,
            TurnIndex = currentTurnIndex,
            IsYourTurn = currentPlayer == player,
            IsAnchored = CombatManager.IsPlayerAnchored(player),
        }
    end)
end

-- ============================================================================
-- QUERIES
-- ============================================================================

function CombatManager.IsInCombat()
    return inCombat
end

function CombatManager.GetCombatants()
    return combatants
end

return CombatManager
