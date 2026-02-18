--[[
    InventoryManager.lua
    Handles weight-based inventory system
    Place in: ServerScriptService/
    
    Features:
    - Weight-based capacity (40 + Defense * 3)
    - Item use and effects
    - Loot distribution (DM controlled)
    - Revival items
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local InventoryManager = {}
InventoryManager.__index = InventoryManager

-- Dependencies
local SessionManager
local DataManager
local StatusManager
local CombatManager

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function InventoryManager.Initialize(sessionMgr, dataMgr, statusMgr, combatMgr)
    SessionManager = sessionMgr
    DataManager = dataMgr
    StatusManager = statusMgr
    CombatManager = combatMgr
    
    -- Set up remotes
    InventoryManager.SetupRemotes()
    
    print("InventoryManager: Initialized")
end

-- ============================================================================
-- INVENTORY OPERATIONS
-- ============================================================================

function InventoryManager.AddItem(player, item)
    if not player or not item then
        return false, "Invalid parameters"
    end
    
    local success, reason = DataManager.AddItem(player, item)
    
    if success then
        -- Notify client
        RemoteSetup.FireClient("InventoryUpdated", player, DataManager.GetData(player).Inventory)
        RemoteSetup.FireClient("ItemPickedUp", player, item)
        
        -- Check for spell unlocks
        if item.SpellUnlock then
            DataManager.UnlockSpell(player, item.SpellUnlock)
        end
    end
    
    return success, reason
end

function InventoryManager.RemoveItem(player, instanceId)
    if not player or not instanceId then
        return nil
    end
    
    local removed = DataManager.RemoveItem(player, instanceId)
    
    if removed then
        -- Notify client
        RemoteSetup.FireClient("InventoryUpdated", player, DataManager.GetData(player).Inventory)
        RemoteSetup.FireClient("ItemDropped", player, removed)
    end
    
    return removed
end

function InventoryManager.GetInventory(player)
    local data = DataManager.GetData(player)
    if data then
        return data.Inventory, data.CurrentWeight
    end
    return {}, 0
end

function InventoryManager.GetMaxWeight(player)
    local data = DataManager.GetData(player)
    if data then
        return GameConfig.CalculateMaxCarryWeight(data.Stats.Defense)
    end
    return GameConfig.BASE_CARRY_WEIGHT
end

-- ============================================================================
-- ITEM USAGE
-- ============================================================================

function InventoryManager.UseItem(player, instanceId)
    if not player or not instanceId then
        return false, "Invalid parameters"
    end
    
    local item = DataManager.GetItem(player, instanceId)
    if not item then
        return false, "Item not found"
    end
    
    local data = DataManager.GetData(player)
    if not data then
        return false, "No character data"
    end
    
    -- Check if item is usable
    if item.Type ~= GameConfig.ItemType.CONSUMABLE then
        -- Non-consumables might have passive effects but aren't "used"
        return false, "This item cannot be used"
    end
    
    -- Process item effects
    local result = InventoryManager.ProcessItemEffects(player, item, data)
    
    -- Remove consumable after use
    if item.Type == GameConfig.ItemType.CONSUMABLE then
        DataManager.RemoveItem(player, instanceId)
    end
    
    -- Notify client
    RemoteSetup.FireClient("ItemUsed", player, item, result)
    RemoteSetup.FireClient("InventoryUpdated", player, data.Inventory)
    
    return true, result
end

function InventoryManager.ProcessItemEffects(player, item, data)
    local result = {
        Effects = {},
    }
    
    -- Healing
    if item.EffectsOnUse and item.EffectsOnUse.HealAmount then
        local heal = item.EffectsOnUse.HealAmount
        local actual = DataManager.ModifyHP(player, heal)
        table.insert(result.Effects, { Type = "Heal", Amount = actual })
        RemoteSetup.FireClient("HPChanged", player, data.Stats.HP, data.Stats.MaxHP)
    end
    
    -- Mana restore
    if item.EffectsOnUse and item.EffectsOnUse.ManaRestore then
        local mana = item.EffectsOnUse.ManaRestore
        local actual = DataManager.ModifyMana(player, mana)
        table.insert(result.Effects, { Type = "Mana", Amount = actual })
        RemoteSetup.FireClient("ManaChanged", player, data.Stats.Mana, data.Stats.MaxMana)
    end
    
    -- Status application
    if item.EffectsOnUse and item.EffectsOnUse.ApplyStatus and StatusManager then
        local statusData = item.EffectsOnUse.ApplyStatus
        StatusManager.ApplyStatus(player, statusData.Name, statusData.Duration, statusData.Strength, nil)
        table.insert(result.Effects, { Type = "Status", Status = statusData.Name })
    end
    
    -- Status removal
    if item.EffectsOnUse and item.EffectsOnUse.RemoveStatus and StatusManager then
        local statuses = item.EffectsOnUse.RemoveStatus
        if type(statuses) == "table" then
            for _, statusName in ipairs(statuses) do
                StatusManager.RemoveStatus(player, statusName)
            end
        else
            StatusManager.RemoveStatus(player, statuses)
        end
        table.insert(result.Effects, { Type = "RemoveStatus" })
    end
    
    -- Revival
    if item.EffectsOnUse and item.EffectsOnUse.Revives then
        -- This is handled specially - requires a target
        result.CanRevive = true
        result.ReviveStrength = item.EffectsOnUse.ReviveStrength or 0.25
    end
    
    -- Gold
    if item.EffectsOnUse and item.EffectsOnUse.GoldAmount then
        DataManager.AddGold(player, item.EffectsOnUse.GoldAmount)
        table.insert(result.Effects, { Type = "Gold", Amount = item.EffectsOnUse.GoldAmount })
        RemoteSetup.FireClient("GoldChanged", player, data.Gold)
    end
    
    return result
end

-- ============================================================================
-- REVIVAL SYSTEM
-- ============================================================================

function InventoryManager.UseRevivalItem(player, instanceId, targetPlayerName)
    if not player or not instanceId then
        return false, "Invalid parameters"
    end
    
    local item = DataManager.GetItem(player, instanceId)
    if not item then
        return false, "Item not found"
    end
    
    -- Check if item can revive
    if not (item.EffectsOnUse and item.EffectsOnUse.Revives) then
        return false, "This item cannot revive"
    end
    
    -- Get target player
    local targetPlayer = Players:FindFirstChild(targetPlayerName)
    if not targetPlayer then
        return false, "Target not found"
    end
    
    -- Check if target is dead
    if not StatusManager or not StatusManager.HasStatus(targetPlayer, "Dead") then
        return false, "Target is not dead"
    end
    
    -- Calculate revive HP
    local targetData = DataManager.GetData(targetPlayer)
    if not targetData then
        return false, "Target has no data"
    end
    
    local reviveStrength = item.EffectsOnUse.ReviveStrength or 0.25
    local reviveHP = math.floor(targetData.Stats.MaxHP * reviveStrength)
    
    -- Perform revival
    if CombatManager then
        CombatManager.RevivePlayer(targetPlayer, reviveHP)
    else
        StatusManager.RemoveStatus(targetPlayer, "Dead")
        DataManager.SetHP(targetPlayer, reviveHP)
    end
    
    -- Remove item
    DataManager.RemoveItem(player, instanceId)
    
    -- Notify
    local data = DataManager.GetData(player)
    RemoteSetup.FireClient("InventoryUpdated", player, data.Inventory)
    
    return true, { Revived = targetPlayerName, HP = reviveHP }
end

-- ============================================================================
-- LOOT DISTRIBUTION
-- ============================================================================

function InventoryManager.GiveLoot(dmPlayer, targetPlayerName, item)
    -- Validate DM
    local valid, reason = SessionManager.ValidateDMAction(dmPlayer, "GiveLoot")
    if not valid then
        return false, reason
    end
    
    -- Get target player
    local targetPlayer = Players:FindFirstChild(targetPlayerName)
    if not targetPlayer then
        return false, "Target not found"
    end
    
    -- Add item to target's inventory
    local success, addReason = InventoryManager.AddItem(targetPlayer, item)
    
    if success then
        -- Notify about loot
        RemoteSetup.FireAllClients("LootDistributed", {
            DM = dmPlayer.Name,
            Player = targetPlayerName,
            Item = item.Name,
            Rarity = item.Rarity,
        })
    end
    
    return success, addReason
end

-- ============================================================================
-- EQUIPMENT BONUSES
-- ============================================================================

function InventoryManager.GetEquipmentBonuses(player)
    local data = DataManager.GetData(player)
    if not data then return {} end
    
    local bonuses = {
        HP = 0,
        Mana = 0,
        BaseDamage = 0,
        Defense = 0,
        Charisma = 0,
        ManaRegenBonus = 0,
    }
    
    for _, item in ipairs(data.Inventory) do
        if item.StatModifiers then
            for stat, value in pairs(item.StatModifiers) do
                if bonuses[stat] then
                    bonuses[stat] = bonuses[stat] + value
                end
            end
        end
    end
    
    return bonuses
end

-- ============================================================================
-- WEIGHT CHECK
-- ============================================================================

function InventoryManager.CheckOverweight(player)
    local data = DataManager.GetData(player)
    if not data then return false end
    
    local maxWeight = GameConfig.CalculateMaxCarryWeight(data.Stats.Defense)
    
    if data.CurrentWeight > maxWeight then
        -- Apply Exhausted status if not already
        if StatusManager and not StatusManager.HasStatus(player, "Exhausted") then
            StatusManager.ApplyStatus(player, "Exhausted", 999, 1, nil)
        end
        return true
    else
        -- Remove Exhausted if it was from overweight
        -- Note: This is simplified; in a full system you'd track the source
        return false
    end
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function InventoryManager.SetupRemotes()
    -- Player uses item
    RemoteSetup.OnServerEvent("PlayerUseItem", function(player, instanceId, targetName)
        -- Check if it's a revival item with target
        local item = DataManager.GetItem(player, instanceId)
        if item and item.EffectsOnUse and item.EffectsOnUse.Revives and targetName then
            InventoryManager.UseRevivalItem(player, instanceId, targetName)
        else
            InventoryManager.UseItem(player, instanceId)
        end
    end)
    
    -- DM gives loot
    RemoteSetup.OnServerEvent("DMGiveLoot", function(player, targetPlayerName, item)
        InventoryManager.GiveLoot(player, targetPlayerName, item)
    end)
    
    -- Get inventory
    RemoteSetup.OnServerInvoke("GetInventory", function(player)
        local data = DataManager.GetData(player)
        if not data then
            return { Inventory = {}, CurrentWeight = 0, MaxWeight = GameConfig.BASE_CARRY_WEIGHT }
        end
        
        return {
            Inventory = data.Inventory,
            CurrentWeight = data.CurrentWeight,
            MaxWeight = GameConfig.CalculateMaxCarryWeight(data.Stats.Defense),
        }
    end)
end

return InventoryManager
