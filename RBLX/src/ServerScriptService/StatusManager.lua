--[[
    StatusManager.lua
    Handles status effect application, removal, and turn-based processing
    Place in: ServerScriptService/
    
    Features:
    - Apply/remove status effects
    - Process turn-based effects (damage over time, healing, etc.)
    - Status stacking for stackable effects
    - DM manual status control
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local StatusEffects = require(ReplicatedStorage.Modules.StatusEffects)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local StatusManager = {}
StatusManager.__index = StatusManager

-- Dependencies
local SessionManager
local DataManager

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function StatusManager.Initialize(sessionMgr, dataMgr)
    SessionManager = sessionMgr
    DataManager = dataMgr
    
    -- Set up remotes
    StatusManager.SetupRemotes()
    
    print("StatusManager: Initialized")
end

-- ============================================================================
-- STATUS APPLICATION
-- ============================================================================

function StatusManager.ApplyStatus(player, statusName, duration, strength, source)
    if not player then return false end
    
    local template = StatusEffects.Get(statusName)
    if not template then
        warn("StatusManager: Unknown status - " .. statusName)
        return false
    end
    
    -- Create status instance
    local statusInstance = StatusEffects.CreateInstance(statusName, duration, strength, source)
    if not statusInstance then
        return false
    end
    
    -- Add to player's data
    DataManager.AddStatus(player, statusInstance)
    
    -- Notify clients
    RemoteSetup.FireAllClients("StatusApplied", {
        Player = player.Name,
        Status = statusName,
        Duration = duration,
        Strength = strength,
        Source = source and source.Name or nil,
        Color = template.Color,
        Icon = template.Icon,
    })
    
    print("StatusManager: Applied " .. statusName .. " to " .. player.Name)
    return true
end

function StatusManager.RemoveStatus(player, statusName)
    if not player then return false end
    
    local removed = DataManager.RemoveStatus(player, statusName)
    
    if removed then
        -- Notify clients
        RemoteSetup.FireAllClients("StatusRemoved", {
            Player = player.Name,
            Status = statusName,
        })
        
        print("StatusManager: Removed " .. statusName .. " from " .. player.Name)
    end
    
    return removed
end

function StatusManager.RemoveAllStatuses(player)
    if not player then return end
    
    local data = DataManager.GetData(player)
    if not data then return end
    
    local statuses = table.clone(data.ActiveStatuses)
    for _, status in ipairs(statuses) do
        StatusManager.RemoveStatus(player, status.Name)
    end
end

-- ============================================================================
-- STATUS QUERIES
-- ============================================================================

function StatusManager.HasStatus(player, statusName)
    if not player then return false end
    
    local statuses = DataManager.GetStatuses(player)
    for _, status in ipairs(statuses) do
        if status.Name == statusName then
            return true
        end
    end
    return false
end

function StatusManager.GetStatus(player, statusName)
    if not player then return nil end
    
    local statuses = DataManager.GetStatuses(player)
    for _, status in ipairs(statuses) do
        if status.Name == statusName then
            return status
        end
    end
    return nil
end

function StatusManager.GetStatusStrength(player, statusName)
    local status = StatusManager.GetStatus(player, statusName)
    if status then
        return status.Strength or 0
    end
    return 0
end

function StatusManager.GetAllStatuses(player)
    if not player then return {} end
    return DataManager.GetStatuses(player)
end

-- ============================================================================
-- STATUS MODIFICATION
-- ============================================================================

function StatusManager.ModifyStatusStrength(player, statusName, amount)
    local status = StatusManager.GetStatus(player, statusName)
    if not status then return end
    
    status.Strength = (status.Strength or 0) + amount
    
    -- Remove if strength drops to 0 or below
    if status.Strength <= 0 then
        StatusManager.RemoveStatus(player, statusName)
    end
end

function StatusManager.ModifyStatusDuration(player, statusName, amount)
    local status = StatusManager.GetStatus(player, statusName)
    if not status then return end
    
    status.Duration = (status.Duration or 0) + amount
    
    -- Remove if duration drops to 0 or below (unless permanent)
    local template = StatusEffects.Get(statusName)
    if status.Duration <= 0 and not (template and template.IsPermanent) then
        StatusManager.RemoveStatus(player, statusName)
    end
end

-- ============================================================================
-- TURN PROCESSING
-- ============================================================================

function StatusManager.ProcessTurnStart(player)
    if not player then return end
    
    local statuses = DataManager.GetStatuses(player)
    local data = DataManager.GetData(player)
    if not data then return end
    
    local toRemove = {}
    
    for _, status in ipairs(statuses) do
        local template = StatusEffects.Get(status.Name)
        if template and template.Effects then
            local effects = template.Effects
            
            -- Damage per turn (poison, burning, bleeding)
            if effects.DamagePerTurn then
                local damage = status.Strength or 1
                DataManager.ModifyHP(player, -damage)
                
                RemoteSetup.FireClient("StatusTick", player, {
                    Status = status.Name,
                    Effect = "Damage",
                    Amount = damage,
                })
                
                RemoteSetup.FireClient("HPChanged", player, data.Stats.HP, data.Stats.MaxHP)
            end
            
            -- Heal per turn (regenerating)
            if effects.HealPerTurn then
                local heal = status.Strength or 1
                DataManager.ModifyHP(player, heal)
                
                RemoteSetup.FireClient("StatusTick", player, {
                    Status = status.Name,
                    Effect = "Heal",
                    Amount = heal,
                })
                
                RemoteSetup.FireClient("HPChanged", player, data.Stats.HP, data.Stats.MaxHP)
            end
        end
        
        -- Decrement duration (unless permanent)
        local template = StatusEffects.Get(status.Name)
        if not (template and template.IsPermanent) then
            status.Duration = (status.Duration or 1) - 1
            if status.Duration <= 0 then
                table.insert(toRemove, status.Name)
            end
        end
    end
    
    -- Remove expired statuses
    for _, statusName in ipairs(toRemove) do
        StatusManager.RemoveStatus(player, statusName)
    end
end

function StatusManager.ProcessTurnEnd(player)
    -- Currently no end-of-turn effects
    -- This can be extended for effects that trigger at turn end
end

-- ============================================================================
-- STAT MODIFIERS
-- ============================================================================

function StatusManager.GetDamageModifier(player)
    if not player then return 0 end
    
    local modifier = 0
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        local template = StatusEffects.Get(status.Name)
        if template and template.Effects and template.Effects.DamageModifier then
            -- Stack if stackable
            local stacks = template.Stackable and status.Strength or 1
            modifier = modifier + (template.Effects.DamageModifier * stacks)
        end
    end
    
    return modifier
end

function StatusManager.GetDefenseModifier(player)
    if not player then return 0 end
    
    local modifier = 0
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        local template = StatusEffects.Get(status.Name)
        if template and template.Effects and template.Effects.DefenseModifier then
            modifier = modifier + template.Effects.DefenseModifier
        end
    end
    
    return modifier
end

function StatusManager.GetSpeedModifier(player)
    if not player then return 0 end
    
    local modifier = 0
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        local template = StatusEffects.Get(status.Name)
        if template and template.Effects and template.Effects.SpeedModifier then
            local stacks = template.Stackable and status.Strength or 1
            modifier = modifier + (template.Effects.SpeedModifier * stacks)
        end
    end
    
    return modifier
end

function StatusManager.GetHealingModifier(player)
    if not player then return 0 end
    
    local modifier = 0
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        local template = StatusEffects.Get(status.Name)
        if template and template.Effects and template.Effects.HealingReceived then
            modifier = modifier + template.Effects.HealingReceived
        end
    end
    
    return modifier
end

function StatusManager.GetRollModifier(player)
    if not player then return 0 end
    
    local modifier = 0
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        local template = StatusEffects.Get(status.Name)
        if template and template.Effects then
            if template.Effects.RollBonus then
                modifier = modifier + template.Effects.RollBonus
            end
            if template.Effects.RollPenalty then
                modifier = modifier + template.Effects.RollPenalty
            end
        end
    end
    
    return modifier
end

-- ============================================================================
-- ACTION RESTRICTIONS
-- ============================================================================

function StatusManager.CanAct(player)
    if not player then return false end
    
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        if StatusEffects.PreventsAction(status.Name) then
            return false
        end
    end
    
    return true
end

function StatusManager.CanMove(player)
    if not player then return false end
    
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        if StatusEffects.PreventsMovement(status.Name) then
            return false
        end
    end
    
    return true
end

function StatusManager.CanCastSpells(player)
    if not player then return false end
    
    local statuses = DataManager.GetStatuses(player)
    
    for _, status in ipairs(statuses) do
        if StatusEffects.PreventsSpellcasting(status.Name) then
            return false
        end
    end
    
    return true
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function StatusManager.SetupRemotes()
    -- DM applies status
    RemoteSetup.OnServerEvent("DMApplyStatus", function(player, targetPlayerName, statusName, duration, strength)
        local valid, reason = SessionManager.ValidateDMAction(player, "ApplyStatus")
        if not valid then
            warn("StatusManager: " .. reason)
            return
        end
        
        local targetPlayer = Players:FindFirstChild(targetPlayerName)
        if targetPlayer then
            StatusManager.ApplyStatus(targetPlayer, statusName, duration, strength, nil)
        end
    end)
    
    -- Get all statuses (for DM GUI)
    RemoteSetup.OnServerInvoke("GetAllStatuses", function(player)
        if not SessionManager.IsDM(player) then
            return {}
        end
        
        return StatusEffects.GetAllNames()
    end)
end

return StatusManager
