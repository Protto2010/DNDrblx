--[[
    StatusEffects.lua
    Definitions for 20+ status effects (physical and psychological)
    Place in: ReplicatedStorage/Modules/
    
    Each status has:
    - Name
    - Type (Physical, Psychological, Magical)
    - Description
    - OnApply: Effect when first applied
    - OnTurnStart: Effect at start of each turn
    - OnTurnEnd: Effect at end of each turn
    - OnRemove: Effect when status expires
    - Stackable: Whether multiple instances stack
]]

local StatusEffects = {}

-- ============================================================================
-- STATUS TYPES
-- ============================================================================
StatusEffects.Type = {
    PHYSICAL = "Physical",
    PSYCHOLOGICAL = "Psychological",
    MAGICAL = "Magical",
    ENVIRONMENTAL = "Environmental",
}

-- ============================================================================
-- STATUS DEFINITIONS
-- ============================================================================
StatusEffects.Effects = {
    -- PHYSICAL STATUS EFFECTS
    Stunned = {
        Name = "Stunned",
        Type = "Physical",
        Description = "Cannot take any actions.",
        Icon = "rbxassetid://0", -- Replace with actual asset
        Color = Color3.fromRGB(255, 255, 0),
        Stackable = false,
        Effects = {
            CanAct = false,
            CanMove = false,
        },
    },

    Poisoned = {
        Name = "Poisoned",
        Type = "Physical",
        Description = "Takes damage at the start of each turn.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(138, 43, 226),
        Stackable = true,
        Effects = {
            DamagePerTurn = true, -- Damage = Strength
        },
    },

    Burning = {
        Name = "Burning",
        Type = "Physical",
        Description = "On fire! Takes fire damage each turn.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 100, 0),
        Stackable = true,
        Effects = {
            DamagePerTurn = true,
            SpreadChance = 0.1, -- Can spread to nearby targets
        },
    },

    Frozen = {
        Name = "Frozen",
        Type = "Physical",
        Description = "Encased in ice. Cannot move.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(135, 206, 250),
        Stackable = false,
        Effects = {
            CanMove = false,
            DefenseModifier = 2, -- Increased defense while frozen
            FireVulnerability = 2, -- Takes double fire damage
        },
    },

    Paralyzed = {
        Name = "Paralyzed",
        Type = "Physical",
        Description = "Body is paralyzed. Cannot take physical actions.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 215, 0),
        Stackable = false,
        Effects = {
            CanAct = false,
            CanMove = false,
            CanCastSpells = true, -- Can still cast spells
        },
    },

    Bleeding = {
        Name = "Bleeding",
        Type = "Physical",
        Description = "Losing blood. Takes damage and leaves a trail.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(139, 0, 0),
        Stackable = true,
        Effects = {
            DamagePerTurn = true,
            MovementDamage = true, -- Extra damage when moving
        },
    },

    Exhausted = {
        Name = "Exhausted",
        Type = "Physical",
        Description = "Too tired to perform at full capacity.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(128, 128, 128),
        Stackable = true,
        Effects = {
            DamageModifier = -0.2, -- 20% less damage per stack
            SpeedModifier = -0.1, -- 10% slower per stack
        },
    },

    Blinded = {
        Name = "Blinded",
        Type = "Physical",
        Description = "Cannot see. Attacks have disadvantage.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(50, 50, 50),
        Stackable = false,
        Effects = {
            AttackDisadvantage = true,
            CannotTarget = true, -- Cannot select targets
        },
    },

    Slowed = {
        Name = "Slowed",
        Type = "Physical",
        Description = "Movement speed drastically reduced.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(100, 149, 237),
        Stackable = true,
        Effects = {
            SpeedModifier = -0.25, -- 25% slower per stack
        },
    },

    Regenerating = {
        Name = "Regenerating",
        Type = "Physical",
        Description = "Healing over time.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(0, 255, 127),
        Stackable = true,
        Effects = {
            HealPerTurn = true, -- Heal = Strength
        },
    },

    -- PSYCHOLOGICAL STATUS EFFECTS
    Fear = {
        Name = "Fear",
        Type = "Psychological",
        Description = "Terrified. Must move away from source of fear.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(75, 0, 130),
        Stackable = false,
        Effects = {
            MustFlee = true,
            AttackPenalty = -3,
            CannotApproach = true,
        },
    },

    Confused = {
        Name = "Confused",
        Type = "Psychological",
        Description = "Disoriented. Actions may fail or target wrong.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 192, 203),
        Stackable = false,
        Effects = {
            ActionFailChance = 0.3,
            RandomTargetChance = 0.2,
        },
    },

    Charmed = {
        Name = "Charmed",
        Type = "Psychological",
        Description = "Sees the charmer as a friend. Cannot attack them.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 105, 180),
        Stackable = false,
        Effects = {
            CannotAttackSource = true,
            TreatsAsFriendly = true,
        },
    },

    Depression = {
        Name = "Depression",
        Type = "Psychological",
        Description = "Overwhelming sadness. Reduced effectiveness.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(70, 70, 70),
        Stackable = true,
        Effects = {
            DamageModifier = -0.15,
            HealingReceived = -0.2,
            ManaRegenModifier = -0.25,
        },
    },

    Inspired = {
        Name = "Inspired",
        Type = "Psychological",
        Description = "Filled with confidence. Improved performance.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 223, 0),
        Stackable = true,
        Effects = {
            DamageModifier = 0.1,
            AttackBonus = 2,
            CharismaBonus = 1,
        },
    },

    Hungry = {
        Name = "Hungry",
        Type = "Psychological",
        Description = "Starving. Stats reduced until fed.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(139, 69, 19),
        Stackable = true,
        Effects = {
            DamageModifier = -0.1,
            SpeedModifier = -0.05,
            ConcentrationPenalty = 1,
        },
    },

    -- MAGICAL STATUS EFFECTS
    Silenced = {
        Name = "Silenced",
        Type = "Magical",
        Description = "Cannot cast spells.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(192, 192, 192),
        Stackable = false,
        Effects = {
            CanCastSpells = false,
        },
    },

    Shielded = {
        Name = "Shielded",
        Type = "Magical",
        Description = "Protected by a magical barrier.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(0, 191, 255),
        Stackable = false,
        Effects = {
            AbsorbDamage = true, -- Absorbs damage = Strength
        },
    },

    Cursed = {
        Name = "Cursed",
        Type = "Magical",
        Description = "Under a dark curse. All rolls have penalty.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(128, 0, 128),
        Stackable = true,
        Effects = {
            RollPenalty = -2,
            HealingReceived = -0.3,
        },
    },

    Weakened = {
        Name = "Weakened",
        Type = "Magical",
        Description = "Strength sapped. Deals less damage.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(169, 169, 169),
        Stackable = true,
        Effects = {
            DamageModifier = -0.2,
            DefenseModifier = -1,
        },
    },

    -- SPECIAL STATUS EFFECTS
    Dead = {
        Name = "Dead",
        Type = "Special",
        Description = "No longer living. Cannot act until revived.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(0, 0, 0),
        Stackable = false,
        IsPermanent = true, -- Does not expire naturally
        Effects = {
            CanAct = false,
            CanMove = false,
            CanCastSpells = false,
            IsAnchored = true,
            UIGreyed = true,
        },
    },

    Invisible = {
        Name = "Invisible",
        Type = "Magical",
        Description = "Cannot be seen. Broken by attacking.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(200, 200, 255),
        Stackable = false,
        Effects = {
            CannotBeTargeted = true,
            BreaksOnAttack = true,
        },
    },

    Hasted = {
        Name = "Hasted",
        Type = "Magical",
        Description = "Moving at incredible speed.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 255, 100),
        Stackable = false,
        Effects = {
            SpeedModifier = 0.5, -- 50% faster
            ExtraAction = true,
        },
    },

    Blessed = {
        Name = "Blessed",
        Type = "Magical",
        Description = "Touched by divine favor.",
        Icon = "rbxassetid://0",
        Color = Color3.fromRGB(255, 255, 200),
        Stackable = false,
        Effects = {
            RollBonus = 2,
            HealingReceived = 0.2,
        },
    },
}

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Get status effect by name
function StatusEffects.Get(name)
    return StatusEffects.Effects[name]
end

-- Check if status prevents action
function StatusEffects.PreventsAction(name)
    local status = StatusEffects.Effects[name]
    if status and status.Effects then
        return status.Effects.CanAct == false
    end
    return false
end

-- Check if status prevents movement
function StatusEffects.PreventsMovement(name)
    local status = StatusEffects.Effects[name]
    if status and status.Effects then
        return status.Effects.CanMove == false
    end
    return false
end

-- Check if status prevents spellcasting
function StatusEffects.PreventsSpellcasting(name)
    local status = StatusEffects.Effects[name]
    if status and status.Effects then
        return status.Effects.CanCastSpells == false
    end
    return false
end

-- Get all status names
function StatusEffects.GetAllNames()
    local names = {}
    for name, _ in pairs(StatusEffects.Effects) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

-- Get statuses by type
function StatusEffects.GetByType(statusType)
    local result = {}
    for name, status in pairs(StatusEffects.Effects) do
        if status.Type == statusType then
            result[name] = status
        end
    end
    return result
end

-- Create a status instance with duration and strength
function StatusEffects.CreateInstance(name, duration, strength, source)
    local template = StatusEffects.Effects[name]
    if not template then
        return nil
    end

    return {
        Name = name,
        Duration = duration or 1,
        Strength = strength or 1,
        Source = source,
        Template = template,
    }
end

return StatusEffects
