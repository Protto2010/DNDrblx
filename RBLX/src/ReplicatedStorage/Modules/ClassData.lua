--[[
    ClassData.lua
    Class definitions with stat scaling per level
    Place in: ReplicatedStorage/Modules/
]]

local ClassData = {}

-- ============================================================================
-- CLASS DEFINITIONS
-- Each class has base stats and per-level scaling
-- ============================================================================

ClassData.Classes = {
    -- MARTIAL CLASSES
    Fighter = {
        Name = "Fighter",
        Description = "A master of martial combat, skilled with weapons and armor.",
        BaseStats = {
            HP = 12,
            Mana = 4,
            BaseDamage = 8,
            Defense = 6,
            Charisma = 3,
        },
        PerLevel = {
            HP = 10,
            Mana = 2,
            BaseDamage = 3,
            Defense = 2,
            Charisma = 0.5,
        },
        PrimaryAbility = "Strength",
        HitDie = 10,
    },

    Barbarian = {
        Name = "Barbarian",
        Description = "A fierce warrior driven by primal rage.",
        BaseStats = {
            HP = 14,
            Mana = 2,
            BaseDamage = 10,
            Defense = 4,
            Charisma = 2,
        },
        PerLevel = {
            HP = 12,
            Mana = 1,
            BaseDamage = 4,
            Defense = 1,
            Charisma = 0.3,
        },
        PrimaryAbility = "Constitution",
        HitDie = 12,
    },

    Paladin = {
        Name = "Paladin",
        Description = "A holy warrior bound to a sacred oath.",
        BaseStats = {
            HP = 10,
            Mana = 8,
            BaseDamage = 7,
            Defense = 5,
            Charisma = 6,
        },
        PerLevel = {
            HP = 8,
            Mana = 4,
            BaseDamage = 2,
            Defense = 2,
            Charisma = 1,
        },
        PrimaryAbility = "Charisma",
        HitDie = 10,
    },

    Ranger = {
        Name = "Ranger",
        Description = "A warrior of the wilderness, skilled in tracking and survival.",
        BaseStats = {
            HP = 10,
            Mana = 6,
            BaseDamage = 7,
            Defense = 4,
            Charisma = 4,
        },
        PerLevel = {
            HP = 8,
            Mana = 3,
            BaseDamage = 3,
            Defense = 1.5,
            Charisma = 0.5,
        },
        PrimaryAbility = "Dexterity",
        HitDie = 10,
    },

    -- ARCANE CLASSES
    Wizard = {
        Name = "Wizard",
        Description = "A scholarly magic-user capable of manipulating reality.",
        BaseStats = {
            HP = 6,
            Mana = 16,
            BaseDamage = 4,
            Defense = 2,
            Charisma = 5,
        },
        PerLevel = {
            HP = 4,
            Mana = 8,
            BaseDamage = 1.5,
            Defense = 0.5,
            Charisma = 0.8,
        },
        PrimaryAbility = "Intelligence",
        HitDie = 6,
    },

    Sorcerer = {
        Name = "Sorcerer",
        Description = "A spellcaster with innate magical power.",
        BaseStats = {
            HP = 6,
            Mana = 14,
            BaseDamage = 5,
            Defense = 2,
            Charisma = 7,
        },
        PerLevel = {
            HP = 4,
            Mana = 7,
            BaseDamage = 2,
            Defense = 0.5,
            Charisma = 1.2,
        },
        PrimaryAbility = "Charisma",
        HitDie = 6,
    },

    Warlock = {
        Name = "Warlock",
        Description = "A wielder of magic derived from a pact with an otherworldly being.",
        BaseStats = {
            HP = 8,
            Mana = 10,
            BaseDamage = 6,
            Defense = 3,
            Charisma = 6,
        },
        PerLevel = {
            HP = 5,
            Mana = 5,
            BaseDamage = 2.5,
            Defense = 1,
            Charisma = 1,
        },
        PrimaryAbility = "Charisma",
        HitDie = 8,
    },

    -- DIVINE CLASSES
    Cleric = {
        Name = "Cleric",
        Description = "A priestly champion who wields divine magic.",
        BaseStats = {
            HP = 8,
            Mana = 12,
            BaseDamage = 5,
            Defense = 4,
            Charisma = 6,
        },
        PerLevel = {
            HP = 6,
            Mana = 6,
            BaseDamage = 1.5,
            Defense = 1.5,
            Charisma = 1,
        },
        PrimaryAbility = "Wisdom",
        HitDie = 8,
    },

    Druid = {
        Name = "Druid",
        Description = "A priest of the Old Faith, wielding nature's power.",
        BaseStats = {
            HP = 8,
            Mana = 11,
            BaseDamage = 5,
            Defense = 3,
            Charisma = 5,
        },
        PerLevel = {
            HP = 6,
            Mana = 5,
            BaseDamage = 2,
            Defense = 1,
            Charisma = 0.8,
        },
        PrimaryAbility = "Wisdom",
        HitDie = 8,
    },

    -- SKILL CLASSES
    Rogue = {
        Name = "Rogue",
        Description = "A scoundrel who uses stealth and trickery to overcome obstacles.",
        BaseStats = {
            HP = 8,
            Mana = 6,
            BaseDamage = 6,
            Defense = 3,
            Charisma = 5,
        },
        PerLevel = {
            HP = 5,
            Mana = 3,
            BaseDamage = 4, -- Sneak attack scaling
            Defense = 1,
            Charisma = 0.7,
        },
        PrimaryAbility = "Dexterity",
        HitDie = 8,
    },

    Bard = {
        Name = "Bard",
        Description = "An inspiring magician whose power echoes the music of creation.",
        BaseStats = {
            HP = 8,
            Mana = 10,
            BaseDamage = 4,
            Defense = 3,
            Charisma = 8,
        },
        PerLevel = {
            HP = 5,
            Mana = 5,
            BaseDamage = 1.5,
            Defense = 1,
            Charisma = 1.5,
        },
        PrimaryAbility = "Charisma",
        HitDie = 8,
    },

    Monk = {
        Name = "Monk",
        Description = "A master of martial arts, harnessing body and soul.",
        BaseStats = {
            HP = 8,
            Mana = 8,
            BaseDamage = 6,
            Defense = 4,
            Charisma = 4,
        },
        PerLevel = {
            HP = 6,
            Mana = 4,
            BaseDamage = 3,
            Defense = 1.5,
            Charisma = 0.5,
        },
        PrimaryAbility = "Dexterity",
        HitDie = 8,
    },
}

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Calculate total stats for a character with multiclassing
function ClassData.CalculateStats(classes)
    local stats = {
        HP = 0,
        MaxHP = 0,
        Mana = 0,
        MaxMana = 0,
        BaseDamage = 0,
        Defense = 0,
        Charisma = 0,
    }

    local totalLevel = 0

    for _, classEntry in ipairs(classes) do
        local classInfo = ClassData.Classes[classEntry.Name]
        if classInfo then
            local level = classEntry.Level or 1

            -- Add base stats (only for first level of first class)
            if totalLevel == 0 then
                stats.HP = stats.HP + classInfo.BaseStats.HP
                stats.Mana = stats.Mana + classInfo.BaseStats.Mana
                stats.BaseDamage = stats.BaseDamage + classInfo.BaseStats.BaseDamage
                stats.Defense = stats.Defense + classInfo.BaseStats.Defense
                stats.Charisma = stats.Charisma + classInfo.BaseStats.Charisma
            end

            -- Add per-level scaling
            stats.HP = stats.HP + (classInfo.PerLevel.HP * level)
            stats.Mana = stats.Mana + (classInfo.PerLevel.Mana * level)
            stats.BaseDamage = stats.BaseDamage + (classInfo.PerLevel.BaseDamage * level)
            stats.Defense = stats.Defense + (classInfo.PerLevel.Defense * level)
            stats.Charisma = stats.Charisma + (classInfo.PerLevel.Charisma * level)

            totalLevel = totalLevel + level
        end
    end

    -- Round stats
    stats.HP = math.floor(stats.HP)
    stats.MaxHP = stats.HP
    stats.Mana = math.floor(stats.Mana)
    stats.MaxMana = stats.Mana
    stats.BaseDamage = math.floor(stats.BaseDamage)
    stats.Defense = math.floor(stats.Defense)
    stats.Charisma = math.floor(stats.Charisma)

    return stats, totalLevel
end

-- Get total level from class list
function ClassData.GetTotalLevel(classes)
    local total = 0
    for _, classEntry in ipairs(classes) do
        total = total + (classEntry.Level or 1)
    end
    return total
end

-- Check if multiclassing would exceed level cap
function ClassData.CanLevelUp(classes, maxLevel)
    maxLevel = maxLevel or 20
    return ClassData.GetTotalLevel(classes) < maxLevel
end

-- Get class by name
function ClassData.GetClass(className)
    return ClassData.Classes[className]
end

-- Get list of all class names
function ClassData.GetClassNames()
    local names = {}
    for name, _ in pairs(ClassData.Classes) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

return ClassData
