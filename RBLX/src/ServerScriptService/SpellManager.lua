--[[
    SpellManager.lua
    Binary spell casting system
    Place in: ServerScriptService/
    
    Features:
    - Binary input validation (0s and 1s only)
    - Spell lookup and execution
    - Mana consumption
    - Invalid spell backlash
    - Status effect application from spells
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local SpellBook = require(ReplicatedStorage.Modules.SpellBook)
local StatusEffects = require(ReplicatedStorage.Modules.StatusEffects)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local SpellManager = {}
SpellManager.__index = SpellManager

-- Dependencies
local SessionManager
local DataManager
local StatusManager
local CombatManager
local DiceManager

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function SpellManager.Initialize(sessionMgr, dataMgr, statusMgr, combatMgr, diceMgr)
    SessionManager = sessionMgr
    DataManager = dataMgr
    StatusManager = statusMgr
    CombatManager = combatMgr
    DiceManager = diceMgr
    
    -- Set up remotes
    SpellManager.SetupRemotes()
    
    print("SpellManager: Initialized")
end

-- ============================================================================
-- SPELL CASTING
-- ============================================================================

function SpellManager.CastSpell(caster, binaryCode, target)
    -- Validate caster
    if not caster then
        return false, "No caster specified"
    end
    
    local casterData = DataManager.GetData(caster)
    if not casterData then
        return false, "No character data"
    end
    
    -- Check if silenced
    if StatusManager and StatusManager.HasStatus(caster, "Silenced") then
        return false, "Cannot cast while silenced"
    end
    
    -- Check if dead
    if StatusManager and StatusManager.HasStatus(caster, "Dead") then
        return false, "Cannot cast while dead"
    end
    
    -- Validate binary code format
    if not SpellBook.IsValidBinary(binaryCode) then
        SpellManager.HandleInvalidSpell(caster, binaryCode, "Invalid characters in spell code")
        return false, "Invalid binary format"
    end
    
    -- Check code length
    if #binaryCode > GameConfig.UI.BINARY_INPUT_MAX_LENGTH then
        SpellManager.HandleInvalidSpell(caster, binaryCode, "Spell code too long")
        return false, "Code too long"
    end
    
    -- Look up spell
    local spell = SpellBook.GetSpell(binaryCode)
    
    if not spell then
        SpellManager.HandleInvalidSpell(caster, binaryCode, "Unknown spell")
        return false, "Unknown spell"
    end
    
    -- Check mana
    if casterData.Stats.Mana < spell.ManaCost then
        return false, "Not enough mana"
    end
    
    -- Check if spell is unlocked (if using unlock system)
    -- For now, all valid codes work
    
    -- Consume mana
    DataManager.ModifyMana(caster, -spell.ManaCost)
    
    -- Execute spell effects
    local success, result = SpellManager.ExecuteSpell(caster, spell, target)
    
    -- Notify clients
    RemoteSetup.FireAllClients("SpellCastResult", {
        Caster = caster.Name,
        SpellName = spell.Name,
        SpellCode = binaryCode,
        Success = success,
        Target = target and target.Name or nil,
        ManaCost = spell.ManaCost,
        Result = result,
    })
    
    -- Update caster's mana display
    RemoteSetup.FireClient("ManaChanged", caster, casterData.Stats.Mana, casterData.Stats.MaxMana)
    
    -- Break invisibility if attacking
    if spell.Category == "Damage" and StatusManager and StatusManager.HasStatus(caster, "Invisible") then
        StatusManager.RemoveStatus(caster, "Invisible")
    end
    
    return success, result
end

-- ============================================================================
-- SPELL EXECUTION
-- ============================================================================

function SpellManager.ExecuteSpell(caster, spell, target)
    local result = {
        SpellName = spell.Name,
        Effects = {},
    }
    
    -- Handle different spell categories
    if spell.Category == "Damage" then
        return SpellManager.ExecuteDamageSpell(caster, spell, target, result)
        
    elseif spell.Category == "Healing" then
        return SpellManager.ExecuteHealingSpell(caster, spell, target, result)
        
    elseif spell.Category == "Buff" then
        return SpellManager.ExecuteBuffSpell(caster, spell, target, result)
        
    elseif spell.Category == "Debuff" then
        return SpellManager.ExecuteDebuffSpell(caster, spell, target, result)
        
    elseif spell.Category == "Utility" then
        return SpellManager.ExecuteUtilitySpell(caster, spell, target, result)
    end
    
    return true, result
end

function SpellManager.ExecuteDamageSpell(caster, spell, target, result)
    -- Get target(s) based on TargetType
    local targets = SpellManager.GetTargets(caster, spell, target)
    
    if #targets == 0 then
        return false, "No valid target"
    end
    
    result.Damage = {}
    
    for _, t in ipairs(targets) do
        local damage = spell.Damage or 0
        
        -- Roll dice if needed and not auto-hit
        if not spell.AutoHit then
            local roll = DiceManager.Roll(20)
            -- Add spell damage bonus from roll (simplified)
            damage = damage + math.floor(roll / 4)
        end
        
        -- Apply damage
        if CombatManager then
            local actualDamage = CombatManager.DealDamage(caster, t, damage, "Magical")
            table.insert(result.Damage, { Target = t.Name, Amount = actualDamage })
        else
            -- Direct damage if no combat manager
            DataManager.ModifyHP(t, -damage)
            table.insert(result.Damage, { Target = t.Name, Amount = damage })
        end
        
        -- Apply status effect
        if spell.StatusApply and StatusManager then
            StatusManager.ApplyStatus(t, spell.StatusApply, spell.StatusDuration, spell.StatusStrength, caster)
        end
        
        -- Handle life steal
        if spell.LifeSteal and spell.LifeSteal > 0 then
            local healAmount = math.floor(damage * spell.LifeSteal)
            DataManager.ModifyHP(caster, healAmount)
            result.LifeSteal = healAmount
        end
    end
    
    return true, result
end

function SpellManager.ExecuteHealingSpell(caster, spell, target, result)
    -- Get target(s)
    local targets = SpellManager.GetTargets(caster, spell, target)
    
    if #targets == 0 then
        -- Self-target for healing if no target
        targets = { caster }
    end
    
    result.Healing = {}
    
    for _, t in ipairs(targets) do
        -- Apply healing
        if spell.HealAmount and spell.HealAmount > 0 then
            local healMod = 1
            
            -- Apply healing modifiers from statuses
            if StatusManager then
                healMod = healMod + StatusManager.GetHealingModifier(t)
            end
            
            local healAmount = math.floor(spell.HealAmount * healMod)
            local actualHeal = DataManager.ModifyHP(t, healAmount)
            
            table.insert(result.Healing, { Target = t.Name, Amount = actualHeal })
            
            -- Update client
            local data = DataManager.GetData(t)
            if data then
                RemoteSetup.FireClient("HPChanged", t, data.Stats.HP, data.Stats.MaxHP)
            end
        end
        
        -- Remove statuses
        if spell.StatusRemove and StatusManager then
            if type(spell.StatusRemove) == "table" then
                for _, statusName in ipairs(spell.StatusRemove) do
                    StatusManager.RemoveStatus(t, statusName)
                end
            end
        end
        
        -- Apply buff status
        if spell.StatusApply and StatusManager then
            StatusManager.ApplyStatus(t, spell.StatusApply, spell.StatusDuration, spell.StatusStrength, caster)
        end
    end
    
    return true, result
end

function SpellManager.ExecuteBuffSpell(caster, spell, target, result)
    local targets = SpellManager.GetTargets(caster, spell, target)
    
    if #targets == 0 then
        targets = { caster }
    end
    
    result.Buffed = {}
    
    for _, t in ipairs(targets) do
        if spell.StatusApply and StatusManager then
            StatusManager.ApplyStatus(t, spell.StatusApply, spell.StatusDuration, spell.StatusStrength, caster)
            table.insert(result.Buffed, t.Name)
        end
    end
    
    return true, result
end

function SpellManager.ExecuteDebuffSpell(caster, spell, target, result)
    local targets = SpellManager.GetTargets(caster, spell, target)
    
    if #targets == 0 then
        return false, "No valid target"
    end
    
    result.Debuffed = {}
    
    for _, t in ipairs(targets) do
        -- Check for save if required
        local saved = false
        if spell.RequiresSave then
            local roll = DiceManager.Roll(20)
            local targetData = DataManager.GetData(t)
            local saveBonus = 0
            
            if targetData and spell.RequiresSave == "Charisma" then
                saveBonus = math.floor(targetData.Stats.Charisma / 2)
            end
            
            -- DC is 10 + caster's charisma bonus
            local casterData = DataManager.GetData(caster)
            local dc = 10
            if casterData then
                dc = 10 + math.floor(casterData.Stats.Charisma / 2)
            end
            
            saved = (roll + saveBonus) >= dc
            result.SaveAttempt = { Roll = roll, DC = dc, Saved = saved }
        end
        
        if not saved then
            if spell.StatusApply and StatusManager then
                StatusManager.ApplyStatus(t, spell.StatusApply, spell.StatusDuration, spell.StatusStrength, caster)
                table.insert(result.Debuffed, t.Name)
            end
        end
    end
    
    return true, result
end

function SpellManager.ExecuteUtilitySpell(caster, spell, target, result)
    result.Effect = spell.Name
    
    -- Handle status removal
    if spell.StatusRemove and StatusManager then
        local targets = SpellManager.GetTargets(caster, spell, target)
        if #targets == 0 then targets = { caster } end
        
        for _, t in ipairs(targets) do
            if spell.StatusRemove == "ALL_MAGICAL" then
                -- Remove all magical statuses
                local statuses = DataManager.GetStatuses(t)
                for i = #statuses, 1, -1 do
                    local status = statuses[i]
                    local template = StatusEffects.Get(status.Name)
                    if template and template.Type == "Magical" then
                        StatusManager.RemoveStatus(t, status.Name)
                    end
                end
            end
        end
    end
    
    -- Apply status if applicable
    if spell.StatusApply and StatusManager then
        StatusManager.ApplyStatus(caster, spell.StatusApply, spell.StatusDuration, spell.StatusStrength, caster)
    end
    
    return true, result
end

-- ============================================================================
-- TARGET HANDLING
-- ============================================================================

function SpellManager.GetTargets(caster, spell, selectedTarget)
    local targets = {}
    
    local targetType = spell.TargetType or "Single"
    
    if targetType == "Self" then
        return { caster }
        
    elseif targetType == "Single" or targetType == "Touch" then
        if selectedTarget then
            return { selectedTarget }
        end
        return {}
        
    elseif targetType == "Area" then
        -- Get all players within radius
        local centerPos
        if selectedTarget and selectedTarget.Character then
            centerPos = selectedTarget.Character:GetPivot().Position
        elseif caster.Character then
            centerPos = caster.Character:GetPivot().Position
        else
            return { caster }
        end
        
        local radius = spell.AreaRadius or 20
        
        for _, player in ipairs(Players:GetPlayers()) do
            if player.Character then
                local playerPos = player.Character:GetPivot().Position
                local distance = (playerPos - centerPos).Magnitude
                
                if distance <= radius then
                    -- Check if spell affects allies only
                    if spell.AffectsAllies then
                        -- Include allies (everyone except enemies)
                        -- For simplicity, include everyone in range
                        table.insert(targets, player)
                    else
                        -- Damage spell, exclude caster
                        if player ~= caster then
                            table.insert(targets, player)
                        end
                    end
                end
            end
        end
        
    elseif targetType == "Cone" then
        -- Simplified: get nearby players in front of caster
        if not caster.Character then return {} end
        
        local hrp = caster.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return {} end
        
        local range = spell.Range or 20
        
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= caster and player.Character then
                local playerHRP = player.Character:FindFirstChild("HumanoidRootPart")
                if playerHRP then
                    local direction = (playerHRP.Position - hrp.Position).Unit
                    local forward = hrp.CFrame.LookVector
                    local dot = direction:Dot(forward)
                    local distance = (playerHRP.Position - hrp.Position).Magnitude
                    
                    -- In front (dot > 0.5) and within range
                    if dot > 0.5 and distance <= range then
                        table.insert(targets, player)
                    end
                end
            end
        end
    end
    
    return targets
end

-- ============================================================================
-- INVALID SPELL HANDLING
-- ============================================================================

function SpellManager.HandleInvalidSpell(caster, binaryCode, reason)
    local casterData = DataManager.GetData(caster)
    if not casterData then return end
    
    -- Apply mana penalty
    DataManager.ModifyMana(caster, -GameConfig.INVALID_SPELL_MANA_PENALTY)
    
    -- Random chance of backlash effect
    local backlash = SpellBook.GetBacklash()
    
    if backlash then
        if backlash.Name == "SelfDamage" then
            -- Deal damage to self
            DataManager.ModifyHP(caster, -backlash.Strength)
        elseif StatusManager then
            -- Apply status effect
            StatusManager.ApplyStatus(caster, backlash.Name, backlash.Duration, backlash.Strength, caster)
        end
    end
    
    -- Notify client
    RemoteSetup.FireClient("InvalidSpellCast", caster, {
        Code = binaryCode,
        Reason = reason,
        ManaPenalty = GameConfig.INVALID_SPELL_MANA_PENALTY,
        Backlash = backlash,
    })
    
    -- Update mana display
    RemoteSetup.FireClient("ManaChanged", caster, casterData.Stats.Mana, casterData.Stats.MaxMana)
    
    print("SpellManager: " .. caster.Name .. " failed to cast spell with code: " .. binaryCode)
end

-- ============================================================================
-- MANA REGENERATION
-- ============================================================================

function SpellManager.RegenerateMana(player)
    local data = DataManager.GetData(player)
    if not data then return end
    
    -- Calculate regen amount
    local totalLevel = 0
    for _, classEntry in ipairs(data.Classes) do
        totalLevel = totalLevel + (classEntry.Level or 1)
    end
    
    -- Get item bonus (if any)
    local itemBonus = 0
    for _, item in ipairs(data.Inventory) do
        if item.StatModifiers and item.StatModifiers.ManaRegenBonus then
            itemBonus = itemBonus + item.StatModifiers.ManaRegenBonus
        end
    end
    
    -- Apply status modifiers
    local regenMod = 1
    if StatusManager then
        -- Check for Depression (reduces mana regen)
        if StatusManager.HasStatus(player, "Depression") then
            regenMod = regenMod - 0.25
        end
    end
    
    local regenAmount = GameConfig.CalculateManaRegen(totalLevel, itemBonus)
    regenAmount = math.floor(regenAmount * regenMod)
    
    -- Apply regen
    local oldMana = data.Stats.Mana
    DataManager.ModifyMana(player, regenAmount)
    
    -- Notify if changed
    if data.Stats.Mana ~= oldMana then
        RemoteSetup.FireClient("ManaChanged", player, data.Stats.Mana, data.Stats.MaxMana)
    end
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function SpellManager.SetupRemotes()
    -- Spell cast request
    RemoteSetup.OnServerEvent("SpellCastRequested", function(player, binaryCode, targetName)
        -- Validate turn in combat
        if CombatManager and CombatManager.IsInCombat() then
            if not CombatManager.IsPlayerTurn(player) then
                RemoteSetup.FireClient("ShowNotification", player, "It's not your turn!")
                return
            end
        end
        
        -- Get target player if specified
        local target = nil
        if targetName then
            target = Players:FindFirstChild(targetName)
        end
        
        SpellManager.CastSpell(player, binaryCode, target)
    end)
    
    -- Validate spell code (for UI hints)
    RemoteSetup.OnServerInvoke("ValidateSpellCode", function(player, binaryCode)
        if not SpellBook.IsValidBinary(binaryCode) then
            return { Valid = false, Reason = "Invalid characters" }
        end
        
        local spell = SpellBook.GetSpell(binaryCode)
        if spell then
            return {
                Valid = true,
                SpellName = spell.Name,
                ManaCost = spell.ManaCost,
                Category = spell.Category,
            }
        else
            return { Valid = false, Reason = "Unknown spell" }
        end
    end)
end

return SpellManager
