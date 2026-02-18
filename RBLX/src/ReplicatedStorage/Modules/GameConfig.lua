--[[
    GameConfig.lua
    Central configuration for the DM-Controlled D&D Session System
    Place in: ReplicatedStorage/Modules/
]]

local GameConfig = {}

-- ============================================================================
-- DM CONFIGURATION
-- ============================================================================
-- Add UserIds of players who can act as DM
GameConfig.DM_USER_IDS = {
    -- 123456789,  -- Replace with actual DM UserIds
}

-- ============================================================================
-- GAME STATES
-- ============================================================================
GameConfig.GameState = {
    WAITING_FOR_DM = "WAITING_FOR_DM",
    SESSION_ACTIVE = "SESSION_ACTIVE",
    EXPLORATION = "EXPLORATION",
    COMBAT = "COMBAT",
    CUTSCENE = "CUTSCENE",
    PAUSED = "PAUSED",
}

-- ============================================================================
-- CHARACTER CONSTANTS
-- ============================================================================
GameConfig.MAX_LEVEL = 20
GameConfig.MULTICLASS_ENABLED = true

-- Base stats for new characters
GameConfig.BASE_STATS = {
    HP = 20,
    MaxHP = 20,
    Mana = 15,
    MaxMana = 15,
    BaseDamage = 5,
    Defense = 2,
    Charisma = 5,
}

-- ============================================================================
-- COMBAT CONSTANTS
-- ============================================================================
GameConfig.DICE_SIDES = 20
GameConfig.MIN_DAMAGE = 0
GameConfig.DICE_ROLL_DURATION = 2.5 -- seconds for dice animation

-- ============================================================================
-- MANA CONSTANTS
-- ============================================================================
GameConfig.BASE_MANA_REGEN = 2
GameConfig.MANA_REGEN_PER_LEVEL = 0.5
GameConfig.INVALID_SPELL_MANA_PENALTY = 5

-- ============================================================================
-- INVENTORY CONSTANTS
-- ============================================================================
GameConfig.BASE_CARRY_WEIGHT = 40
GameConfig.CARRY_WEIGHT_PER_DEFENSE = 3

-- ============================================================================
-- ITEM RARITIES
-- ============================================================================
GameConfig.Rarity = {
    COMMON = "Common",
    UNCOMMON = "Uncommon",
    RARE = "Rare",
    EPIC = "Epic",
    LEGENDARY = "Legendary",
    MYTHIC = "Mythic",
}

GameConfig.RarityColors = {
    Common = Color3.fromRGB(150, 150, 150),
    Uncommon = Color3.fromRGB(30, 255, 30),
    Rare = Color3.fromRGB(30, 144, 255),
    Epic = Color3.fromRGB(163, 53, 238),
    Legendary = Color3.fromRGB(255, 165, 0),
    Mythic = Color3.fromRGB(255, 0, 0),
}

-- ============================================================================
-- ITEM TYPES
-- ============================================================================
GameConfig.ItemType = {
    WEAPON = "Weapon",
    ARMOR = "Armor",
    CONSUMABLE = "Consumable",
    SPELL_COMPONENT = "SpellComponent",
    QUEST = "Quest",
    CURRENCY = "Currency",
    TOOL = "Tool",
    ACCESSORY = "Accessory",
}

-- ============================================================================
-- DEATH & REVIVAL
-- ============================================================================
GameConfig.DEATH_STATE = "Dead"
GameConfig.REVIVAL_REQUIRES_ITEM = true

-- ============================================================================
-- DATA PERSISTENCE
-- ============================================================================
GameConfig.DATASTORE_NAME = "DMSessionData_v1"
GameConfig.AUTOSAVE_INTERVAL = 60 -- seconds

-- ============================================================================
-- UI CONSTANTS
-- ============================================================================
GameConfig.UI = {
    HUD_UPDATE_RATE = 0.1, -- seconds
    STATUS_ICON_SIZE = UDim2.new(0, 32, 0, 32),
    BINARY_INPUT_MAX_LENGTH = 12,
}

-- ============================================================================
-- EXPLORATION
-- ============================================================================
GameConfig.HIDDEN_AREA_TRANSPARENCY = 1
GameConfig.REVEALED_AREA_TRANSPARENCY = 0
GameConfig.HIDDEN_AREA_COLLISION = true

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

function GameConfig.IsDM(player)
    if not player then return false end
    for _, dmId in ipairs(GameConfig.DM_USER_IDS) do
        if player.UserId == dmId then
            return true
        end
    end
    return false
end

function GameConfig.CalculateMaxCarryWeight(defense)
    return GameConfig.BASE_CARRY_WEIGHT + (defense * GameConfig.CARRY_WEIGHT_PER_DEFENSE)
end

function GameConfig.CalculateManaRegen(level, itemBonus)
    itemBonus = itemBonus or 0
    return GameConfig.BASE_MANA_REGEN + (level * GameConfig.MANA_REGEN_PER_LEVEL) + itemBonus
end

function GameConfig.CalculateDamage(baseDamage, diceRoll, targetDefense)
    local raw = (baseDamage + diceRoll) - targetDefense
    return math.max(raw, GameConfig.MIN_DAMAGE)
end

return GameConfig
