--[[
    DataManager.lua
    Handles DataStore persistence for character data
    Place in: ServerScriptService/
    
    Stores:
    - Level, XP, Classes (multiclass)
    - Gold
    - Inventory
    - Stats
    - Unlocked spell codes
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local ClassData = require(ReplicatedStorage.Modules.ClassData)

local DataManager = {}
DataManager.__index = DataManager

-- ============================================================================
-- DATA STORE SETUP
-- ============================================================================

local dataStore
local isStudio = RunService:IsStudio()

-- In Studio, we might want to use a mock or test datastore
if not isStudio then
    dataStore = DataStoreService:GetDataStore(GameConfig.DATASTORE_NAME)
end

-- Cache of player data
local playerDataCache = {}

-- Autosave tracking
local lastSaveTime = {}

-- ============================================================================
-- DEFAULT CHARACTER DATA
-- ============================================================================

local function GetDefaultCharacterData()
    return {
        -- Identity
        CharacterName = "Unnamed Hero",
        
        -- Classes (multiclass support)
        Classes = {
            { Name = "Fighter", Level = 1 }
        },
        
        -- Experience
        XP = 0,
        XPToNextLevel = 300,
        
        -- Currency
        Gold = 50,
        
        -- Inventory
        Inventory = {},
        CurrentWeight = 0,
        
        -- Stats (calculated from classes)
        Stats = {
            HP = 22,
            MaxHP = 22,
            Mana = 6,
            MaxMana = 6,
            BaseDamage = 11,
            Defense = 8,
            Charisma = 3,
        },
        
        -- Status Effects (active)
        ActiveStatuses = {},
        
        -- Unlocked spell codes (some start unlocked based on class)
        UnlockedSpells = {},
        
        -- Meta
        CreatedAt = os.time(),
        LastPlayed = os.time(),
        TotalPlayTime = 0,
    }
end

-- ============================================================================
-- CORE FUNCTIONS
-- ============================================================================

function DataManager.LoadData(player)
    local userId = player.UserId
    local key = "Player_" .. userId
    
    -- Check cache first
    if playerDataCache[userId] then
        return playerDataCache[userId]
    end
    
    local data = nil
    local success, result = pcall(function()
        if dataStore then
            return dataStore:GetAsync(key)
        end
        return nil
    end)
    
    if success and result then
        data = result
        -- Migrate old data if needed
        data = DataManager.MigrateData(data)
    else
        -- Create new character
        data = GetDefaultCharacterData()
        
        -- Calculate initial stats from default class
        local stats, _ = ClassData.CalculateStats(data.Classes)
        data.Stats = stats
        
        if not success then
            warn("DataManager: Failed to load data for " .. player.Name .. ": " .. tostring(result))
        end
    end
    
    -- Update last played
    data.LastPlayed = os.time()
    
    -- Cache the data
    playerDataCache[userId] = data
    lastSaveTime[userId] = os.time()
    
    return data
end

function DataManager.SaveData(player)
    local userId = player.UserId
    local key = "Player_" .. userId
    local data = playerDataCache[userId]
    
    if not data then
        warn("DataManager: No data to save for " .. player.Name)
        return false
    end
    
    -- Update play time
    if lastSaveTime[userId] then
        data.TotalPlayTime = data.TotalPlayTime + (os.time() - lastSaveTime[userId])
    end
    data.LastPlayed = os.time()
    
    local success, result = pcall(function()
        if dataStore then
            dataStore:SetAsync(key, data)
        end
    end)
    
    if success then
        lastSaveTime[userId] = os.time()
        return true
    else
        warn("DataManager: Failed to save data for " .. player.Name .. ": " .. tostring(result))
        return false
    end
end

function DataManager.GetData(player)
    local userId = player.UserId
    return playerDataCache[userId]
end

function DataManager.SetData(player, newData)
    local userId = player.UserId
    playerDataCache[userId] = newData
end

-- ============================================================================
-- DATA MIGRATION
-- ============================================================================

function DataManager.MigrateData(data)
    -- Add any missing fields from the default template
    local default = GetDefaultCharacterData()
    
    for key, value in pairs(default) do
        if data[key] == nil then
            data[key] = value
        end
    end
    
    return data
end

-- ============================================================================
-- STAT OPERATIONS
-- ============================================================================

function DataManager.RecalculateStats(player)
    local data = DataManager.GetData(player)
    if not data then return end
    
    local currentHP = data.Stats.HP
    local currentMana = data.Stats.Mana
    local oldMaxHP = data.Stats.MaxHP
    local oldMaxMana = data.Stats.MaxMana
    
    -- Calculate new stats from classes
    local newStats, _ = ClassData.CalculateStats(data.Classes)
    
    -- Preserve current HP/Mana ratios
    if oldMaxHP > 0 then
        local hpRatio = currentHP / oldMaxHP
        newStats.HP = math.floor(newStats.MaxHP * hpRatio)
    end
    if oldMaxMana > 0 then
        local manaRatio = currentMana / oldMaxMana
        newStats.Mana = math.floor(newStats.MaxMana * manaRatio)
    end
    
    data.Stats = newStats
end

function DataManager.ModifyHP(player, amount)
    local data = DataManager.GetData(player)
    if not data then return 0 end
    
    local oldHP = data.Stats.HP
    data.Stats.HP = math.clamp(data.Stats.HP + amount, 0, data.Stats.MaxHP)
    return data.Stats.HP - oldHP -- Return actual change
end

function DataManager.ModifyMana(player, amount)
    local data = DataManager.GetData(player)
    if not data then return 0 end
    
    local oldMana = data.Stats.Mana
    data.Stats.Mana = math.clamp(data.Stats.Mana + amount, 0, data.Stats.MaxMana)
    return data.Stats.Mana - oldMana -- Return actual change
end

function DataManager.SetHP(player, amount)
    local data = DataManager.GetData(player)
    if not data then return end
    
    data.Stats.HP = math.clamp(amount, 0, data.Stats.MaxHP)
end

function DataManager.SetMana(player, amount)
    local data = DataManager.GetData(player)
    if not data then return end
    
    data.Stats.Mana = math.clamp(amount, 0, data.Stats.MaxMana)
end

-- ============================================================================
-- XP AND LEVELING
-- ============================================================================

function DataManager.AddXP(player, amount)
    local data = DataManager.GetData(player)
    if not data then return false end
    
    data.XP = data.XP + amount
    
    -- Check for level up
    local leveledUp = false
    while data.XP >= data.XPToNextLevel do
        local totalLevel = ClassData.GetTotalLevel(data.Classes)
        if totalLevel >= GameConfig.MAX_LEVEL then
            break
        end
        
        data.XP = data.XP - data.XPToNextLevel
        leveledUp = true
        
        -- Increase level of primary class (first in list)
        if data.Classes[1] then
            data.Classes[1].Level = data.Classes[1].Level + 1
        end
        
        -- Calculate new XP requirement
        data.XPToNextLevel = math.floor(data.XPToNextLevel * 1.5)
        
        -- Recalculate stats
        DataManager.RecalculateStats(player)
        
        -- Heal to full on level up
        data.Stats.HP = data.Stats.MaxHP
        data.Stats.Mana = data.Stats.MaxMana
    end
    
    return leveledUp
end

function DataManager.AddClass(player, className)
    local data = DataManager.GetData(player)
    if not data then return false end
    
    -- Check if multiclassing is enabled
    if not GameConfig.MULTICLASS_ENABLED then
        return false
    end
    
    -- Check level cap
    local totalLevel = ClassData.GetTotalLevel(data.Classes)
    if totalLevel >= GameConfig.MAX_LEVEL then
        return false
    end
    
    -- Check if class exists
    if not ClassData.GetClass(className) then
        return false
    end
    
    -- Check if already has this class
    for _, classEntry in ipairs(data.Classes) do
        if classEntry.Name == className then
            return false -- Already has this class
        end
    end
    
    -- Add new class at level 1
    table.insert(data.Classes, { Name = className, Level = 1 })
    
    -- Recalculate stats
    DataManager.RecalculateStats(player)
    
    return true
end

-- ============================================================================
-- GOLD
-- ============================================================================

function DataManager.AddGold(player, amount)
    local data = DataManager.GetData(player)
    if not data then return end
    
    data.Gold = math.max(0, data.Gold + amount)
end

function DataManager.RemoveGold(player, amount)
    local data = DataManager.GetData(player)
    if not data then return false end
    
    if data.Gold >= amount then
        data.Gold = data.Gold - amount
        return true
    end
    return false
end

-- ============================================================================
-- INVENTORY
-- ============================================================================

function DataManager.AddItem(player, item)
    local data = DataManager.GetData(player)
    if not data then return false end
    
    local maxWeight = GameConfig.CalculateMaxCarryWeight(data.Stats.Defense)
    local newWeight = data.CurrentWeight + (item.Weight or 0)
    
    if newWeight > maxWeight then
        return false, "Inventory full - too heavy"
    end
    
    -- Generate unique ID for item
    item.InstanceId = item.InstanceId or (tostring(os.time()) .. "_" .. math.random(1000, 9999))
    
    table.insert(data.Inventory, item)
    data.CurrentWeight = newWeight
    
    return true
end

function DataManager.RemoveItem(player, instanceId)
    local data = DataManager.GetData(player)
    if not data then return nil end
    
    for i, item in ipairs(data.Inventory) do
        if item.InstanceId == instanceId then
            local removed = table.remove(data.Inventory, i)
            data.CurrentWeight = data.CurrentWeight - (removed.Weight or 0)
            return removed
        end
    end
    
    return nil
end

function DataManager.GetItem(player, instanceId)
    local data = DataManager.GetData(player)
    if not data then return nil end
    
    for _, item in ipairs(data.Inventory) do
        if item.InstanceId == instanceId then
            return item
        end
    end
    
    return nil
end

-- ============================================================================
-- STATUS EFFECTS
-- ============================================================================

function DataManager.AddStatus(player, statusInstance)
    local data = DataManager.GetData(player)
    if not data then return end
    
    -- Check if status already exists (for non-stackable)
    for i, existing in ipairs(data.ActiveStatuses) do
        if existing.Name == statusInstance.Name then
            local template = require(ReplicatedStorage.Modules.StatusEffects).Get(statusInstance.Name)
            if template and not template.Stackable then
                -- Replace with new (refresh duration)
                data.ActiveStatuses[i] = statusInstance
                return
            end
        end
    end
    
    table.insert(data.ActiveStatuses, statusInstance)
end

function DataManager.RemoveStatus(player, statusName)
    local data = DataManager.GetData(player)
    if not data then return end
    
    for i = #data.ActiveStatuses, 1, -1 do
        if data.ActiveStatuses[i].Name == statusName then
            table.remove(data.ActiveStatuses, i)
            return true
        end
    end
    return false
end

function DataManager.GetStatuses(player)
    local data = DataManager.GetData(player)
    if not data then return {} end
    return data.ActiveStatuses
end

-- ============================================================================
-- SPELL UNLOCKS
-- ============================================================================

function DataManager.UnlockSpell(player, spellCode)
    local data = DataManager.GetData(player)
    if not data then return end
    
    if not table.find(data.UnlockedSpells, spellCode) then
        table.insert(data.UnlockedSpells, spellCode)
    end
end

function DataManager.HasSpellUnlocked(player, spellCode)
    local data = DataManager.GetData(player)
    if not data then return false end
    
    return table.find(data.UnlockedSpells, spellCode) ~= nil
end

-- ============================================================================
-- AUTOSAVE
-- ============================================================================

function DataManager.StartAutosave()
    spawn(function()
        while true do
            wait(GameConfig.AUTOSAVE_INTERVAL)
            for _, player in ipairs(Players:GetPlayers()) do
                if playerDataCache[player.UserId] then
                    DataManager.SaveData(player)
                end
            end
        end
    end)
end

-- ============================================================================
-- CLEANUP
-- ============================================================================

function DataManager.OnPlayerLeaving(player)
    local userId = player.UserId
    
    -- Save data
    if playerDataCache[userId] then
        DataManager.SaveData(player)
        playerDataCache[userId] = nil
        lastSaveTime[userId] = nil
    end
end

-- Connect player leaving
Players.PlayerRemoving:Connect(DataManager.OnPlayerLeaving)

-- Handle server shutdown
game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        DataManager.OnPlayerLeaving(player)
    end
end)

return DataManager
