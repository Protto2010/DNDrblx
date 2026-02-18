--[[
    ItemCreator.lua
    Extremely flexible dynamic item creation system for DM
    Place in: ServerScriptService/
    
    The DM can create items with any combination of:
    - Stat modifiers
    - Status application/removal
    - Mana regen bonus
    - Damage multipliers
    - Revival capability
    - Heal amount
    - Curse effects
    - Passive bonuses
    - Rarity
    - Gold value
    - Weight
    - Spell unlocks
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local ItemCreator = {}
ItemCreator.__index = ItemCreator

-- Dependencies
local SessionManager
local InventoryManager

-- ============================================================================
-- ITEM TEMPLATES (Preset items for quick creation)
-- ============================================================================

ItemCreator.Templates = {
    -- HEALING ITEMS
    HealthPotion = {
        Name = "Health Potion",
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = 0.5,
        Value = 50,
        Rarity = GameConfig.Rarity.COMMON,
        EffectsOnUse = {
            HealAmount = 20,
        },
        Description = "Restores 20 HP when consumed.",
    },
    
    GreaterHealthPotion = {
        Name = "Greater Health Potion",
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = 0.5,
        Value = 150,
        Rarity = GameConfig.Rarity.UNCOMMON,
        EffectsOnUse = {
            HealAmount = 50,
        },
        Description = "Restores 50 HP when consumed.",
    },
    
    ManaPotion = {
        Name = "Mana Potion",
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = 0.5,
        Value = 75,
        Rarity = GameConfig.Rarity.COMMON,
        EffectsOnUse = {
            ManaRestore = 25,
        },
        Description = "Restores 25 Mana when consumed.",
    },
    
    -- REVIVAL ITEMS
    PhoenixFeather = {
        Name = "Phoenix Feather",
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = 0.1,
        Value = 500,
        Rarity = GameConfig.Rarity.RARE,
        EffectsOnUse = {
            Revives = true,
            ReviveStrength = 0.5, -- Revive at 50% HP
        },
        Description = "A magical feather that can bring the dead back to life.",
    },
    
    ResurrectionScroll = {
        Name = "Resurrection Scroll",
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = 0.2,
        Value = 1000,
        Rarity = GameConfig.Rarity.EPIC,
        EffectsOnUse = {
            Revives = true,
            ReviveStrength = 1.0, -- Revive at full HP
        },
        Description = "An ancient scroll containing powerful revival magic.",
    },
    
    -- WEAPONS
    IronSword = {
        Name = "Iron Sword",
        Type = GameConfig.ItemType.WEAPON,
        Weight = 3,
        Value = 100,
        Rarity = GameConfig.Rarity.COMMON,
        StatModifiers = {
            BaseDamage = 5,
        },
        Description = "A sturdy iron sword.",
    },
    
    FlamingGreatsword = {
        Name = "Flaming Greatsword",
        Type = GameConfig.ItemType.WEAPON,
        Weight = 8,
        Value = 800,
        Rarity = GameConfig.Rarity.RARE,
        StatModifiers = {
            BaseDamage = 15,
        },
        PassiveEffects = {
            OnHit = {
                ApplyStatus = { Name = "Burning", Duration = 2, Strength = 3 }
            }
        },
        Description = "A massive sword wreathed in flames.",
    },
    
    -- ARMOR
    LeatherArmor = {
        Name = "Leather Armor",
        Type = GameConfig.ItemType.ARMOR,
        Weight = 5,
        Value = 50,
        Rarity = GameConfig.Rarity.COMMON,
        StatModifiers = {
            Defense = 2,
        },
        Description = "Basic leather armor providing light protection.",
    },
    
    DragonscaleArmor = {
        Name = "Dragonscale Armor",
        Type = GameConfig.ItemType.ARMOR,
        Weight = 15,
        Value = 2000,
        Rarity = GameConfig.Rarity.LEGENDARY,
        StatModifiers = {
            Defense = 10,
            HP = 20,
        },
        PassiveEffects = {
            FireResistance = 0.5, -- 50% fire damage reduction
        },
        Description = "Armor forged from the scales of an ancient dragon.",
    },
    
    -- ACCESSORIES
    RingOfMana = {
        Name = "Ring of Mana",
        Type = GameConfig.ItemType.ACCESSORY,
        Weight = 0.1,
        Value = 300,
        Rarity = GameConfig.Rarity.UNCOMMON,
        StatModifiers = {
            Mana = 10,
            ManaRegenBonus = 1,
        },
        Description = "A ring that enhances magical power.",
    },
    
    AmuletOfProtection = {
        Name = "Amulet of Protection",
        Type = GameConfig.ItemType.ACCESSORY,
        Weight = 0.2,
        Value = 400,
        Rarity = GameConfig.Rarity.RARE,
        StatModifiers = {
            Defense = 3,
        },
        PassiveEffects = {
            StatusImmunity = { "Poisoned" },
        },
        Description = "An amulet that wards against poison.",
    },
    
    -- SPELL COMPONENTS
    SpellTome_Fireball = {
        Name = "Tome of Fireball",
        Type = GameConfig.ItemType.SPELL_COMPONENT,
        Weight = 2,
        Value = 500,
        Rarity = GameConfig.Rarity.RARE,
        SpellUnlock = "100100", -- Fireball binary code
        Description = "An ancient tome containing the secrets of the Fireball spell.",
    },
    
    -- CURSED ITEMS
    CursedRing = {
        Name = "Cursed Ring",
        Type = GameConfig.ItemType.ACCESSORY,
        Weight = 0.1,
        Value = 0,
        Rarity = GameConfig.Rarity.EPIC,
        StatModifiers = {
            BaseDamage = 10,
        },
        PassiveEffects = {
            OnEquip = {
                ApplyStatus = { Name = "Cursed", Duration = 999, Strength = 2 }
            },
            CannotUnequip = true,
        },
        Description = "A ring of great power... at a terrible cost.",
    },
}

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function ItemCreator.Initialize(sessionMgr, inventoryMgr)
    SessionManager = sessionMgr
    InventoryManager = inventoryMgr
    
    -- Set up remotes
    ItemCreator.SetupRemotes()
    
    print("ItemCreator: Initialized")
end

-- ============================================================================
-- ITEM CREATION
-- ============================================================================

-- Create an item from a template
function ItemCreator.CreateFromTemplate(templateName)
    local template = ItemCreator.Templates[templateName]
    if not template then
        warn("ItemCreator: Unknown template - " .. templateName)
        return nil
    end
    
    -- Deep copy the template
    local item = ItemCreator.DeepCopy(template)
    item.InstanceId = ItemCreator.GenerateId()
    
    return item
end

-- Create a fully custom item
function ItemCreator.CreateCustomItem(itemData)
    local item = {
        -- Required fields
        Name = itemData.Name or "Custom Item",
        Type = itemData.Type or GameConfig.ItemType.CONSUMABLE,
        Weight = itemData.Weight or 1,
        Value = itemData.Value or 0,
        Rarity = itemData.Rarity or GameConfig.Rarity.COMMON,
        Description = itemData.Description or "",
        
        -- Instance ID
        InstanceId = ItemCreator.GenerateId(),
    }
    
    -- Optional: Stat modifiers
    if itemData.StatModifiers then
        item.StatModifiers = {}
        for stat, value in pairs(itemData.StatModifiers) do
            item.StatModifiers[stat] = value
        end
    end
    
    -- Optional: Effects on use (for consumables)
    if itemData.EffectsOnUse then
        item.EffectsOnUse = ItemCreator.DeepCopy(itemData.EffectsOnUse)
    end
    
    -- Optional: Passive effects
    if itemData.PassiveEffects then
        item.PassiveEffects = ItemCreator.DeepCopy(itemData.PassiveEffects)
    end
    
    -- Optional: Spell unlock
    if itemData.SpellUnlock then
        item.SpellUnlock = itemData.SpellUnlock
    end
    
    return item
end

-- Quick builders for common item types
function ItemCreator.CreateHealingItem(name, healAmount, weight, value, rarity)
    return ItemCreator.CreateCustomItem({
        Name = name,
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = weight or 0.5,
        Value = value or healAmount * 2,
        Rarity = rarity or GameConfig.Rarity.COMMON,
        EffectsOnUse = {
            HealAmount = healAmount,
        },
        Description = "Restores " .. healAmount .. " HP.",
    })
end

function ItemCreator.CreateWeapon(name, damage, weight, value, rarity, statusOnHit)
    local item = ItemCreator.CreateCustomItem({
        Name = name,
        Type = GameConfig.ItemType.WEAPON,
        Weight = weight or 3,
        Value = value or damage * 20,
        Rarity = rarity or GameConfig.Rarity.COMMON,
        StatModifiers = {
            BaseDamage = damage,
        },
        Description = "A weapon dealing +" .. damage .. " damage.",
    })
    
    if statusOnHit then
        item.PassiveEffects = {
            OnHit = {
                ApplyStatus = statusOnHit
            }
        }
    end
    
    return item
end

function ItemCreator.CreateArmor(name, defense, hpBonus, weight, value, rarity)
    return ItemCreator.CreateCustomItem({
        Name = name,
        Type = GameConfig.ItemType.ARMOR,
        Weight = weight or 5,
        Value = value or defense * 25,
        Rarity = rarity or GameConfig.Rarity.COMMON,
        StatModifiers = {
            Defense = defense,
            HP = hpBonus or 0,
        },
        Description = "Armor providing +" .. defense .. " defense.",
    })
end

function ItemCreator.CreateRevivalItem(name, reviveStrength, weight, value, rarity)
    return ItemCreator.CreateCustomItem({
        Name = name,
        Type = GameConfig.ItemType.CONSUMABLE,
        Weight = weight or 0.2,
        Value = value or 500,
        Rarity = rarity or GameConfig.Rarity.RARE,
        EffectsOnUse = {
            Revives = true,
            ReviveStrength = reviveStrength or 0.5,
        },
        Description = "Can revive a fallen ally at " .. math.floor((reviveStrength or 0.5) * 100) .. "% HP.",
    })
end

function ItemCreator.CreateSpellTome(name, spellCode, weight, value, rarity)
    return ItemCreator.CreateCustomItem({
        Name = name,
        Type = GameConfig.ItemType.SPELL_COMPONENT,
        Weight = weight or 2,
        Value = value or 500,
        Rarity = rarity or GameConfig.Rarity.RARE,
        SpellUnlock = spellCode,
        Description = "A tome containing arcane knowledge.",
    })
end

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

function ItemCreator.GenerateId()
    return tostring(os.time()) .. "_" .. math.random(10000, 99999)
end

function ItemCreator.DeepCopy(original)
    local copy
    if type(original) == "table" then
        copy = {}
        for key, value in pairs(original) do
            copy[ItemCreator.DeepCopy(key)] = ItemCreator.DeepCopy(value)
        end
        setmetatable(copy, ItemCreator.DeepCopy(getmetatable(original)))
    else
        copy = original
    end
    return copy
end

function ItemCreator.GetTemplateNames()
    local names = {}
    for name, _ in pairs(ItemCreator.Templates) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function ItemCreator.SetupRemotes()
    -- DM spawns item
    RemoteSetup.OnServerEvent("DMSpawnItem", function(player, targetPlayerName, itemData)
        local valid, reason = SessionManager.ValidateDMAction(player, "SpawnItem")
        if not valid then
            warn("ItemCreator: " .. reason)
            return
        end
        
        local item
        
        -- Check if it's a template name or custom data
        if type(itemData) == "string" then
            item = ItemCreator.CreateFromTemplate(itemData)
        else
            item = ItemCreator.CreateCustomItem(itemData)
        end
        
        if not item then
            warn("ItemCreator: Failed to create item")
            return
        end
        
        -- Give to player via InventoryManager
        if InventoryManager and targetPlayerName then
            InventoryManager.GiveLoot(player, targetPlayerName, item)
        end
    end)
    
    -- Get all templates (for DM GUI)
    RemoteSetup.OnServerInvoke("GetAllItems", function(player)
        if not SessionManager.IsDM(player) then
            return {}
        end
        
        local templates = {}
        for name, template in pairs(ItemCreator.Templates) do
            templates[name] = {
                Name = template.Name,
                Type = template.Type,
                Rarity = template.Rarity,
                Description = template.Description,
            }
        end
        
        return templates
    end)
end

return ItemCreator
