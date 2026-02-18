--[[
    SpellBook.lua
    Binary spell codes and their effects
    Place in: ReplicatedStorage/Modules/
    
    Spells are cast by entering binary combinations.
    Invalid combinations result in mana penalty and possible backlash.
]]

local SpellBook = {}

-- ============================================================================
-- SPELL CATEGORIES
-- ============================================================================
SpellBook.Category = {
    DAMAGE = "Damage",
    HEALING = "Healing",
    BUFF = "Buff",
    DEBUFF = "Debuff",
    UTILITY = "Utility",
    SUMMON = "Summon",
}

-- ============================================================================
-- SPELL DATABASE
-- Key: Binary code (string of 0s and 1s)
-- ============================================================================
SpellBook.Spells = {
    -- DAMAGE SPELLS (Prefix: 10)
    ["101001"] = {
        Name = "Firebolt",
        Description = "Launches a bolt of fire at a target.",
        Category = "Damage",
        ManaCost = 10,
        Damage = 30,
        StatusApply = "Burning",
        StatusDuration = 3,
        StatusStrength = 5,
        TargetType = "Single",
        Range = 60,
    },

    ["101010"] = {
        Name = "Ice Shard",
        Description = "Hurls a shard of ice that may freeze the target.",
        Category = "Damage",
        ManaCost = 12,
        Damage = 25,
        StatusApply = "Frozen",
        StatusDuration = 2,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 50,
    },

    ["101100"] = {
        Name = "Lightning Strike",
        Description = "Calls down a bolt of lightning.",
        Category = "Damage",
        ManaCost = 18,
        Damage = 45,
        StatusApply = "Stunned",
        StatusDuration = 1,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 80,
    },

    ["101111"] = {
        Name = "Poison Spray",
        Description = "Releases a cloud of toxic gas.",
        Category = "Damage",
        ManaCost = 8,
        Damage = 15,
        StatusApply = "Poisoned",
        StatusDuration = 5,
        StatusStrength = 8,
        TargetType = "Cone",
        Range = 20,
    },

    ["100111"] = {
        Name = "Magic Missile",
        Description = "Fires unerring missiles of magical force.",
        Category = "Damage",
        ManaCost = 6,
        Damage = 20,
        StatusApply = nil,
        TargetType = "Single",
        Range = 120,
        AutoHit = true,
    },

    ["100100"] = {
        Name = "Fireball",
        Description = "A massive explosion of flames.",
        Category = "Damage",
        ManaCost = 25,
        Damage = 55,
        StatusApply = "Burning",
        StatusDuration = 3,
        StatusStrength = 10,
        TargetType = "Area",
        Range = 100,
        AreaRadius = 20,
    },

    ["100110"] = {
        Name = "Necrotic Touch",
        Description = "Drains life from the target.",
        Category = "Damage",
        ManaCost = 15,
        Damage = 35,
        StatusApply = "Weakened",
        StatusDuration = 3,
        StatusStrength = 2,
        TargetType = "Touch",
        Range = 5,
        LifeSteal = 0.3,
    },

    -- HEALING SPELLS (Prefix: 11)
    ["110001"] = {
        Name = "Cure Wounds",
        Description = "Heals a moderate amount of HP.",
        Category = "Healing",
        ManaCost = 12,
        HealAmount = 25,
        StatusRemove = {"Bleeding", "Poisoned"},
        TargetType = "Touch",
        Range = 5,
    },

    ["110010"] = {
        Name = "Greater Healing",
        Description = "Heals a significant amount of HP.",
        Category = "Healing",
        ManaCost = 20,
        HealAmount = 50,
        StatusRemove = {"Bleeding", "Poisoned", "Weakened"},
        TargetType = "Touch",
        Range = 5,
    },

    ["110100"] = {
        Name = "Mass Heal",
        Description = "Heals all nearby allies.",
        Category = "Healing",
        ManaCost = 35,
        HealAmount = 30,
        StatusRemove = {"Bleeding"},
        TargetType = "Area",
        Range = 0,
        AreaRadius = 30,
        AffectsAllies = true,
    },

    ["110111"] = {
        Name = "Regenerate",
        Description = "Grants regeneration over time.",
        Category = "Healing",
        ManaCost = 18,
        HealAmount = 0,
        StatusApply = "Regenerating",
        StatusDuration = 5,
        StatusStrength = 8,
        TargetType = "Touch",
        Range = 5,
    },

    ["111000"] = {
        Name = "Purify",
        Description = "Removes negative status effects.",
        Category = "Healing",
        ManaCost = 15,
        HealAmount = 5,
        StatusRemove = {"Poisoned", "Cursed", "Blinded", "Confused", "Fear"},
        TargetType = "Touch",
        Range = 5,
    },

    -- BUFF SPELLS (Prefix: 01)
    ["010001"] = {
        Name = "Shield",
        Description = "Creates a magical barrier.",
        Category = "Buff",
        ManaCost = 10,
        StatusApply = "Shielded",
        StatusDuration = 5,
        StatusStrength = 15,
        TargetType = "Self",
    },

    ["010010"] = {
        Name = "Inspire",
        Description = "Fills the target with courage.",
        Category = "Buff",
        ManaCost = 8,
        StatusApply = "Inspired",
        StatusDuration = 4,
        StatusStrength = 3,
        TargetType = "Single",
        Range = 30,
    },

    ["010100"] = {
        Name = "Haste",
        Description = "Increases the target's speed.",
        Category = "Buff",
        ManaCost = 15,
        StatusApply = "Hasted",
        StatusDuration = 3,
        StatusStrength = 2,
        TargetType = "Single",
        Range = 30,
    },

    ["010111"] = {
        Name = "Bless",
        Description = "Divine favor grants bonuses to attacks.",
        Category = "Buff",
        ManaCost = 12,
        StatusApply = "Blessed",
        StatusDuration = 5,
        StatusStrength = 2,
        TargetType = "Area",
        Range = 0,
        AreaRadius = 20,
        AffectsAllies = true,
    },

    -- DEBUFF SPELLS (Prefix: 00)
    ["001001"] = {
        Name = "Hex",
        Description = "Curses the target, weakening them.",
        Category = "Debuff",
        ManaCost = 10,
        StatusApply = "Cursed",
        StatusDuration = 5,
        StatusStrength = 3,
        TargetType = "Single",
        Range = 60,
    },

    ["001010"] = {
        Name = "Fear",
        Description = "Strikes terror into the target.",
        Category = "Debuff",
        ManaCost = 12,
        StatusApply = "Fear",
        StatusDuration = 3,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 40,
    },

    ["001100"] = {
        Name = "Blind",
        Description = "Blinds the target temporarily.",
        Category = "Debuff",
        ManaCost = 8,
        StatusApply = "Blinded",
        StatusDuration = 2,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 30,
    },

    ["001111"] = {
        Name = "Slow",
        Description = "Drastically reduces the target's speed.",
        Category = "Debuff",
        ManaCost = 14,
        StatusApply = "Slowed",
        StatusDuration = 4,
        StatusStrength = 2,
        TargetType = "Single",
        Range = 50,
    },

    ["000110"] = {
        Name = "Silence",
        Description = "Prevents the target from casting spells.",
        Category = "Debuff",
        ManaCost = 16,
        StatusApply = "Silenced",
        StatusDuration = 3,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 40,
    },

    ["000011"] = {
        Name = "Paralyze",
        Description = "Freezes the target in place.",
        Category = "Debuff",
        ManaCost = 20,
        StatusApply = "Paralyzed",
        StatusDuration = 2,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 30,
    },

    ["000101"] = {
        Name = "Charm",
        Description = "Makes the target friendly toward you.",
        Category = "Debuff",
        ManaCost = 18,
        StatusApply = "Charmed",
        StatusDuration = 3,
        StatusStrength = 1,
        TargetType = "Single",
        Range = 30,
        RequiresSave = "Charisma",
    },

    -- UTILITY SPELLS (Mixed prefixes)
    ["111111"] = {
        Name = "Dispel Magic",
        Description = "Removes all magical effects from target.",
        Category = "Utility",
        ManaCost = 20,
        StatusRemove = "ALL_MAGICAL",
        TargetType = "Single",
        Range = 60,
    },

    ["000000"] = {
        Name = "Detect Magic",
        Description = "Reveals magical auras nearby.",
        Category = "Utility",
        ManaCost = 5,
        TargetType = "Self",
        Duration = 10,
    },

    ["111001"] = {
        Name = "Teleport",
        Description = "Instantly moves to a seen location.",
        Category = "Utility",
        ManaCost = 30,
        TargetType = "Self",
        Range = 100,
    },

    ["011011"] = {
        Name = "Invisibility",
        Description = "Becomes invisible until acting.",
        Category = "Utility",
        ManaCost = 20,
        StatusApply = "Invisible",
        StatusDuration = 10,
        StatusStrength = 1,
        TargetType = "Self",
    },
}

-- ============================================================================
-- BACKLASH EFFECTS (For invalid spells)
-- ============================================================================
SpellBook.BacklashEffects = {
    {
        Name = "Confused",
        Duration = 2,
        Strength = 1,
        Chance = 0.3,
    },
    {
        Name = "Stunned",
        Duration = 1,
        Strength = 1,
        Chance = 0.2,
    },
    {
        Name = "Weakened",
        Duration = 2,
        Strength = 1,
        Chance = 0.25,
    },
    {
        Name = "SelfDamage",
        Duration = 0,
        Strength = 10,
        Chance = 0.25,
    },
}

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Validate if a binary code exists
function SpellBook.IsValidCode(code)
    return SpellBook.Spells[code] ~= nil
end

-- Get spell by code
function SpellBook.GetSpell(code)
    return SpellBook.Spells[code]
end

-- Get a random backlash effect
function SpellBook.GetBacklash()
    local roll = math.random()
    local cumulative = 0
    
    for _, effect in ipairs(SpellBook.BacklashEffects) do
        cumulative = cumulative + effect.Chance
        if roll <= cumulative then
            return effect
        end
    end
    
    return SpellBook.BacklashEffects[1] -- Default to first effect
end

-- Validate binary string (only 0s and 1s)
function SpellBook.IsValidBinary(input)
    return input:match("^[01]+$") ~= nil
end

-- Get all spells by category
function SpellBook.GetSpellsByCategory(category)
    local result = {}
    for code, spell in pairs(SpellBook.Spells) do
        if spell.Category == category then
            result[code] = spell
        end
    end
    return result
end

-- Get all spell codes (for unlocking system)
function SpellBook.GetAllCodes()
    local codes = {}
    for code, _ in pairs(SpellBook.Spells) do
        table.insert(codes, code)
    end
    return codes
end

return SpellBook
